import 'dart:io';
import 'dart:async';
import 'package:audioplayers/audioplayers.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' hide AuthProvider;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/location_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/voice_recorder_service.dart';
import '../../utils/app_routes.dart';
import '../../utils/customer_call.dart';

class ChatMessage {
  final String id;
  String text;
  final bool isMe;
  final String time;
  final String type;
  final String? path;
  final String? replyToId;
  final String? replyToText;
  ChatMessage({
    required this.id,
    required this.text,
    required this.isMe,
    required this.time,
    this.type = 'text',
    this.path,
    this.replyToId,
    this.replyToText,
  });

  factory ChatMessage.fromDocument(
    QueryDocumentSnapshot<Map<String, dynamic>> document,
    String? currentUid,
  ) {
    final data = document.data();
    final createdAt = data['createdAt'];
    final time = createdAt is Timestamp
        ? DateFormat.jm().format(createdAt.toDate())
        : '';
    final storedType = data['type'] as String? ?? 'text';
    final type = storedType == 'audio' ? 'voice' : storedType;
    return ChatMessage(
      id: document.id,
      text: data['text'] as String? ?? '',
      isMe: data['senderUid'] == currentUid,
      time: time,
      type: type,
      path: data['mediaUrl'] as String?,
      replyToId: data['replyToMessageId'] as String?,
      replyToText: data['replyToText'] as String?,
    );
  }
}

class ConversationScreen extends StatefulWidget {
  final String customerName;
  final String orderId;

  const ConversationScreen({
    super.key,
    required this.customerName,
    required this.orderId,
  });

  @override
  State<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends State<ConversationScreen> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();
  final FocusNode _focusNode = FocusNode();
  final _recorder = VoiceRecorderService();
  final _player = AudioPlayer();

  ChatMessage? _replyingTo;
  bool _isSending = false;
  bool _isRecording = false;
  bool _recordingBusy = false;
  Stream<QuerySnapshot<Map<String, dynamic>>>? _messagesStream;

  @override
  void initState() {
    super.initState();
    if (Firebase.apps.isNotEmpty && widget.orderId.isNotEmpty) {
      _messagesStream = FirebaseFirestore.instance
          .collection('service_requests')
          .doc(widget.orderId)
          .collection('messages')
          .orderBy('createdAt', descending: true)
          .limit(200)
          .snapshots();
    }
  }

  @override
  void dispose() {
    if (_isRecording) unawaited(_recorder.cancel());
    unawaited(_player.dispose());
    _messageController.dispose();
    _scrollController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  Future<bool> _sendMessage({
    String type = 'text',
    String? path,
    String? customText,
  }) async {
    final text = customText ?? _messageController.text.trim();
    if (type == 'text' && text.isEmpty) return false;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null || widget.orderId.isEmpty) {
      _showMessage('Sign in and open a valid job to send messages.');
      return false;
    }

    final auth = context.read<AuthProvider>();
    if (type != 'text' &&
        (!['image', 'audio'].contains(type) || path == null)) {
      _showMessage('This attachment type is not available.');
      return false;
    }

    setState(() => _isSending = true);
    try {
      final mediaUrl = type == 'image'
          ? await CloudinaryService()
              .uploadImage(File(path!), folder: 'chat-media')
          : type == 'audio'
              ? await CloudinaryService()
                  .uploadAudio(File(path!), folder: 'chat-media')
              : null;
      await FirebaseFirestore.instance
          .collection('service_requests')
          .doc(widget.orderId)
          .collection('messages')
          .add({
        'senderUid': uid,
        'senderRole': 'partner',
        'senderName': (auth.name ?? 'Partner').length > 120
            ? (auth.name ?? 'Partner').substring(0, 120)
            : auth.name ?? 'Partner',
        'type': type,
        'text': type == 'image'
            ? 'Photo'
            : type == 'audio'
                ? 'Voice message'
                : text,
        'mediaUrl': mediaUrl,
        'fileName': null,
        'replyToMessageId': _replyingTo?.id,
        'replyToSender': _replyingTo?.isMe == true ? 'partner' : 'customer',
        'replyToText': _replyingTo == null
            ? null
            : _replyingTo!.text.length > 500
                ? _replyingTo!.text.substring(0, 500)
                : _replyingTo!.text,
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return true;
      if (type == 'text' && customText == null) _messageController.clear();
      setState(() => _replyingTo = null);
      _scrollToBottom();
      return true;
    } on FirebaseException catch (error) {
      _showMessage(error.message ?? 'Message could not be sent.');
      return false;
    } on Exception catch (error) {
      _showMessage('Attachment could not be sent: $error');
      return false;
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _toggleRecording() async {
    if (_recordingBusy || _isSending) return;
    if (Firebase.apps.isEmpty || FirebaseAuth.instance.currentUser == null) {
      _showMessage('Sign in before recording a message.');
      return;
    }
    setState(() => _recordingBusy = true);
    try {
      if (_isRecording) {
        final path = await _recorder.stop();
        if (!mounted) return;
        setState(() => _isRecording = false);
        if (path != null) {
          final sent = await _sendMessage(type: 'audio', path: path);
          if (sent) {
            final file = File(path);
            if (await file.exists()) await file.delete();
          } else {
            _showMessage('Recording kept on this device at $path.');
          }
        }
      } else {
        final directory = await getTemporaryDirectory();
        final path =
            '${directory.path}${Platform.pathSeparator}voice_${DateTime.now().microsecondsSinceEpoch}.m4a';
        await _recorder.start(path);
        if (!mounted) {
          await _recorder.cancel();
          return;
        }
        setState(() => _isRecording = true);
      }
    } catch (error) {
      if (mounted) setState(() => _isRecording = false);
      _showMessage('Voice recording failed: $error');
    } finally {
      if (mounted) setState(() => _recordingBusy = false);
    }
  }

  Future<void> _playAudio(String url) async {
    try {
      await _player.play(UrlSource(url));
    } catch (error) {
      _showMessage('Could not play audio: $error');
    }
  }

  void _openImage(String url) {
    Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => Scaffold(
            appBar: AppBar(title: const Text('Photo')),
            body: Center(
              child: InteractiveViewer(
                child: Image.network(
                  url,
                  errorBuilder: (_, __, ___) =>
                      const Text('Could not load image.'),
                ),
              ),
            ),
          ),
        ));
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.minScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _deleteMessage(ChatMessage msg) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (msg.isMe)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Delete for everyone'),
                onTap: () async {
                  Navigator.pop(ctx);
                  try {
                    await FirebaseFirestore.instance
                        .collection('service_requests')
                        .doc(widget.orderId)
                        .collection('messages')
                        .doc(msg.id)
                        .delete();
                  } on FirebaseException catch (error) {
                    _showMessage(
                      error.message ?? 'Message could not be deleted.',
                    );
                  }
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  void _setReply(ChatMessage msg) {
    setState(() => _replyingTo = msg);
    _focusNode.requestFocus();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source, imageQuality: 70);
    if (picked != null) {
      _sendMessage(type: 'image', path: picked.path, customText: 'Photo');
    }
  }

  void _sendLocation() {
    final loc = Provider.of<LocationProvider>(context, listen: false);
    final locText = loc.address.isNotEmpty
        ? loc.address
        : loc.currentLocation == 'Select Location'
            ? ''
            : loc.currentLocation;
    if (locText.isEmpty) {
      _showMessage('Choose a location before sharing it.');
      return;
    }
    _sendMessage(customText: 'Location: $locText');
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showAttachSheet() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _attachOption(Icons.camera_alt, 'Camera', Colors.pink, () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.camera);
                  }),
                  _attachOption(Icons.photo, 'Gallery', Colors.purple, () {
                    Navigator.pop(ctx);
                    _pickImage(ImageSource.gallery);
                  }),
                  _attachOption(Icons.location_on, 'Location', Colors.green,
                      () {
                    Navigator.pop(ctx);
                    _sendLocation();
                  }),
                ],
              ),
              const SizedBox(height: 12),
            ],
          ),
        ),
      ),
    );
  }

  Widget _attachOption(
      IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          CircleAvatar(
            radius: 28,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 26),
          ),
          const SizedBox(height: 6),
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFECE5DD),
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
        titleSpacing: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: Colors.white24,
              child: Text(
                widget.customerName.isNotEmpty
                    ? widget.customerName[0].toUpperCase()
                    : 'C',
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.customerName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call),
            tooltip: 'Call customer',
            onPressed: () => callCustomer(context, widget.orderId),
          ),
          IconButton(
            icon: const Icon(Icons.shopping_bag_outlined),
            tooltip: 'Go to Order',
            onPressed: () {
              Navigator.pushNamed(
                context,
                AppRoutes.jobDetails,
                arguments: {'jobId': widget.orderId},
              );
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _messagesStream == null
                ? const Center(
                    child: Text('Sign in to view this conversation.'),
                  )
                : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _messagesStream,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) {
                        return const Center(
                          child: Text(
                            'Could not load messages. Try again later.',
                          ),
                        );
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(),
                        );
                      }
                      final documents = snapshot.data!.docs;
                      if (documents.isEmpty) {
                        return Center(
                          child: Text(
                            'No messages yet',
                            style: TextStyle(color: Colors.grey.shade600),
                          ),
                        );
                      }
                      final currentUid = FirebaseAuth.instance.currentUser?.uid;
                      final messages = documents
                          .map((document) => ChatMessage.fromDocument(
                                document,
                                currentUid,
                              ))
                          .toList();
                      return ListView.builder(
                        controller: _scrollController,
                        reverse: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 10,
                        ),
                        itemCount: messages.length,
                        itemBuilder: (context, index) =>
                            _buildBubble(messages[index]),
                      );
                    },
                  ),
          ),

          // Reply bar
          if (_replyingTo != null)
            Container(
              color: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  Container(
                      width: 4, height: 40, color: const Color(0xFF075E54)),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _replyingTo!.isMe ? 'You' : widget.customerName,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 13,
                            color: Color(0xFF075E54),
                          ),
                        ),
                        Text(
                          _replyingTo!.text,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 13, color: Colors.grey.shade700),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => setState(() => _replyingTo = null),
                  ),
                ],
              ),
            ),

          // Input bar
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: SafeArea(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: _showAttachSheet,
                    icon: const Icon(Icons.attach_file),
                    color: Colors.grey.shade700,
                  ),
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _messageController,
                              focusNode: _focusNode,
                              decoration: const InputDecoration(
                                hintText: 'Type a message',
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(
                                    horizontal: 16, vertical: 10),
                              ),
                              textCapitalization: TextCapitalization.sentences,
                              maxLines: 5,
                              minLines: 1,
                              onChanged: (_) => setState(() {}),
                              onSubmitted: (_) => _sendMessage(),
                              enabled: !_isSending,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    tooltip: _isRecording
                        ? 'Stop and send recording'
                        : 'Record voice message',
                    onPressed:
                        _recordingBusy || _isSending ? null : _toggleRecording,
                    icon: Icon(_isRecording ? Icons.stop_circle : Icons.mic),
                    color: _isRecording ? Colors.red : const Color(0xFF075E54),
                  ),
                  CircleAvatar(
                    radius: 24,
                    backgroundColor: const Color(0xFF075E54),
                    child: IconButton(
                      onPressed:
                          _isSending || _messageController.text.trim().isEmpty
                              ? null
                              : _sendMessage,
                      icon: _isSending
                          ? const SizedBox(
                              height: 18,
                              width: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(
                              Icons.send,
                              color: Colors.white,
                              size: 22,
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubble(ChatMessage msg) {
    final isMe = msg.isMe;
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () {
          showModalBottomSheet(
            context: context,
            builder: (ctx) => SafeArea(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ListTile(
                    leading: const Icon(Icons.reply),
                    title: const Text('Reply'),
                    onTap: () {
                      Navigator.pop(ctx);
                      _setReply(msg);
                    },
                  ),
                  if (msg.isMe)
                    ListTile(
                      leading:
                          const Icon(Icons.delete_outline, color: Colors.red),
                      title: const Text('Delete'),
                      onTap: () {
                        Navigator.pop(ctx);
                        _deleteMessage(msg);
                      },
                    ),
                  ListTile(
                    leading: const Icon(Icons.copy),
                    title: const Text('Copy'),
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: msg.text));
                      Navigator.pop(ctx);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Copied')),
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
        onHorizontalDragEnd: (details) {
          if (details.primaryVelocity != null &&
              details.primaryVelocity! > 200) {
            _setReply(msg);
          }
        },
        child: Container(
          margin: EdgeInsets.only(
            bottom: 4,
            left: isMe ? 60 : 8,
            right: isMe ? 8 : 60,
          ),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFFDCF8C6) : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(12),
                topRight: const Radius.circular(12),
                bottomLeft: Radius.circular(isMe ? 12 : 2),
                bottomRight: Radius.circular(isMe ? 2 : 12),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 2,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (msg.replyToText != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(8),
                    margin: const EdgeInsets.only(bottom: 4),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(6),
                      border: const Border(
                        left: BorderSide(color: Color(0xFF075E54), width: 3),
                      ),
                    ),
                    child: Text(
                      msg.replyToText!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style:
                          TextStyle(fontSize: 12, color: Colors.grey.shade700),
                    ),
                  ),
                ],
                if (msg.type == 'image' && msg.path != null)
                  GestureDetector(
                    onTap: () => _openImage(msg.path!),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        msg.path!,
                        width: 200,
                        height: 180,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          width: 200,
                          height: 120,
                          color: Colors.grey.shade200,
                          child: const Icon(Icons.broken_image),
                        ),
                      ),
                    ),
                  )
                else if (msg.type == 'voice')
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: 'Play voice message',
                        onPressed: msg.path == null
                            ? null
                            : () => _playAudio(msg.path!),
                        icon: const Icon(Icons.play_circle_fill),
                      ),
                      const SizedBox(width: 8),
                      const Text('Audio message'),
                    ],
                  )
                else
                  Text(msg.text,
                      style: const TextStyle(fontSize: 15, height: 1.3)),
                const SizedBox(height: 2),
                Align(
                  alignment: Alignment.bottomRight,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        msg.time,
                        style: TextStyle(
                            fontSize: 10, color: Colors.grey.shade600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
