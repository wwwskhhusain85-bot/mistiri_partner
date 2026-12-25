const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { setGlobalOptions } = require("firebase-functions/v2");
const { defineSecret } = require("firebase-functions/params");
const { initializeApp } = require("firebase-admin/app");
const { getFirestore } = require("firebase-admin/firestore");
const { getMessaging } = require("firebase-admin/messaging");
const crypto = require("node:crypto");
const { RtcTokenBuilder, RtcRole } = require("agora-token");
const {
  onDocumentCreated,
  onDocumentUpdated,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");

setGlobalOptions({ maxInstances: 10 });
initializeApp();
const db = getFirestore();

const agoraAppId = defineSecret("AGORA_APP_ID");
const agoraAppCertificate = defineSecret("AGORA_APP_CERTIFICATE");

async function deviceTokensFor(uid) {
  const snapshot = await db
    .collection("users")
    .doc(uid)
    .collection("device_tokens")
    .get();
  return snapshot.docs
    .map((document) => document.data().token)
    .filter((token) => typeof token === "string" && token.length > 0);
}

async function sendPush(tokens, message) {
  const uniqueTokens = [...new Set(tokens)];
  for (let index = 0; index < uniqueTokens.length; index += 500) {
    const batch = uniqueTokens.slice(index, index + 500);
    if (batch.length > 0) {
      await getMessaging().sendEachForMulticast({
        ...message,
        tokens: batch,
      });
    }
  }
}

exports.notifyPartnerApproval = onDocumentUpdated(
  { document: "partner_profiles/{partnerId}", region: "asia-south1" },
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    if (before?.approvalStatus !== "pending" ||
        after?.approvalStatus !== "approved") return;
    const tokens = await deviceTokensFor(event.params.partnerId);
    const uniqueTokens = [...new Set(tokens)];
    for (let index = 0; index < uniqueTokens.length; index += 500) {
      const response = await getMessaging().sendEachForMulticast({
        tokens: uniqueTokens.slice(index, index + 500),
        notification: {
          title: "Partner approved",
          body: "Your partner profile is approved. You can go online for jobs.",
        },
        data: {type: "partner_approved"},
      });
      if (response.failureCount > 0) {
        throw new Error(`Partner approval notification failed for ${response.failureCount} device(s).`);
      }
    }
  },
);

exports.notifyIncomingCall = onDocumentWritten(
  "service_requests/{requestId}/calls/active",
  async (event) => {
    const before = event.data?.before.data();
    const call = event.data?.after.data();
    if (call?.status !== "ringing" || before?.status === "ringing") return;

    const requestSnapshot = await db
      .collection("service_requests")
      .doc(event.params.requestId)
      .get();
    if (!requestSnapshot.exists) return;
    const request = requestSnapshot.data();
    const recipientUid =
      call.callerUid === request.customerUid
        ? request.partnerUid
        : request.customerUid;
    if (typeof recipientUid !== "string" || !recipientUid) return;

    const callerName =
      call.callerUid === request.customerUid
        ? request.customerName || "Customer"
        : request.providerName || "Your partner";
    const tokens = await deviceTokensFor(recipientUid);
    await sendPush(tokens, {
      notification: {
        title: "Incoming call",
        body: `${callerName} is calling`,
      },
      data: {
        type: "incoming_call",
        requestId: event.params.requestId,
        callerName: String(callerName),
      },
      android: {
        priority: "high",
        notification: {
          channelId: "incoming_calls",
          priority: "max",
          sound: "default",
        },
      },
      apns: {
        payload: { aps: { sound: "default", "content-available": 1 } },
      },
    });
  },
);

exports.notifyMatchingPartners = onDocumentCreated(
  "service_requests/{requestId}",
  async (event) => {
    const request = event.data?.data();
    if (!request || request.status !== "searching") return;
    const profiles = await db
      .collection("partner_profiles")
      .where("isOnline", "==", true)
      .get();
    const matchingProfiles = profiles.docs.filter((document) => {
      const profile = document.data();
      return (
        profile.approvalStatus === "approved" &&
        profile.role === request.role &&
        Array.isArray(profile.categories) &&
        profile.categories.includes(request.category)
      );
    });
    const tokenLists = await Promise.all(
      matchingProfiles.map((document) => deviceTokensFor(document.id)),
    );
    const tokens = tokenLists.flat();
    if (tokens.length === 0) return;

    const dateTime =
      request.dateTime && typeof request.dateTime.toDate === "function"
        ? request.dateTime.toDate()
        : null;
    const formattedTime = dateTime
      ? dateTime.toLocaleString("en-IN", {
          day: "numeric",
          month: "short",
          hour: "numeric",
          minute: "2-digit",
        })
      : "Time not specified";
    const customerName = request.customerName || "New customer";
    const serviceArea = request.serviceArea || "Location shared after accepting";
    const imageUrl =
      typeof request.photo === "string" && request.photo.startsWith("https://")
        ? request.photo
        : undefined;
    const message = {
      notification: {
        title: `New job · ${customerName}`,
        body: `${formattedTime} · ${serviceArea}`,
        ...(imageUrl ? { imageUrl } : {}),
      },
      data: {
        type: "job_request",
        requestId: event.params.requestId,
        customerName: String(customerName),
        serviceArea: String(serviceArea),
        dateTime: dateTime ? dateTime.toISOString() : "",
        photo: imageUrl || "",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "job_alerts",
          priority: "high",
          sound: "default",
          ...(imageUrl ? { imageUrl } : {}),
        },
      },
    };
    await sendPush(tokens, message);
  },
);

exports.notifyRescheduleProposal = onDocumentUpdated(
  "service_requests/{requestId}",
  async (event) => {
    const before = event.data?.before.data();
    const after = event.data?.after.data();
    const proposal = after?.rescheduleProposal;
    if (
      !before ||
      !after ||
      after.status !== "accepted" ||
      !proposal ||
      proposal.proposedBy !== after.partnerUid ||
      before.rescheduleProposal?.proposedAt?.isEqual?.(proposal.proposedAt)
    ) {
      return;
    }

    const tokens = await deviceTokensFor(after.customerUid);
    if (tokens.length === 0) return;
    const proposedDate =
      proposal.dateTime && typeof proposal.dateTime.toDate === "function"
        ? proposal.dateTime.toDate()
        : null;
    const formattedTime = proposedDate
      ? proposedDate.toLocaleString("en-IN", {
          day: "numeric",
          month: "short",
          hour: "numeric",
          minute: "2-digit",
        })
      : "Open your booking to review";
    await sendPush(tokens, {
      notification: {
        title: "Appointment time change request",
        body: `${after.providerName || "Your partner"} proposed ${formattedTime}`,
      },
      data: {
        type: "reschedule_proposal",
        requestId: event.params.requestId,
        dateTime: proposedDate ? proposedDate.toISOString() : "",
      },
      android: {
        priority: "high",
        notification: {
          channelId: "job_alerts",
          sound: "default",
        },
      },
    });
  },
);

exports.generateAgoraToken = onCall(
  { secrets: [agoraAppId, agoraAppCertificate] },
  async (request) => {
    if (!request.auth) {
      throw new HttpsError("unauthenticated", "Login required to generate call token.");
    }

    const channelName = String(request.data?.channelName || "").trim();
    if (!/^[A-Za-z0-9_]{1,64}$/.test(channelName)) {
      throw new HttpsError("invalid-argument", "A valid booking channel is required.");
    }

    const serviceRequest = await db
      .collection("service_requests")
      .doc(channelName)
      .get();
    if (!serviceRequest.exists) {
      throw new HttpsError("not-found", "Booking not found.");
    }

    const data = serviceRequest.data();
    const callerUid = request.auth.uid;
    const isCustomer = data.customerUid === callerUid;
    let isAssignedPartner = false;
    if (data.partnerUid === callerUid) {
      const profile = await db.collection("partner_profiles").doc(callerUid).get();
      isAssignedPartner =
        profile.exists && profile.data().approvalStatus === "approved";
    }
    if (
      (!isCustomer && !isAssignedPartner) ||
      !["accepted", "running", "completed"].includes(data.status)
    ) {
      throw new HttpsError("permission-denied", "You cannot join this booking call.");
    }

    const uid =
      (crypto.createHash("sha256").update(callerUid).digest().readUInt32BE(0) &
        0x7fffffff) ||
      1;
    const expireSeconds = 3600;
    const currentTimestamp = Math.floor(Date.now() / 1000);
    const privilegeExpiredTs = currentTimestamp + expireSeconds;

    const token = RtcTokenBuilder.buildTokenWithUid(
      agoraAppId.value(),
      agoraAppCertificate.value(),
      channelName,
      uid,
      RtcRole.PUBLISHER,
      privilegeExpiredTs,
      privilegeExpiredTs
    );

    return {
      token,
      channelName,
      uid,
    };
  }
);