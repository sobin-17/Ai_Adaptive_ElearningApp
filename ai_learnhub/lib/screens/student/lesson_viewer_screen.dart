// ==================== LESSON VIEWER SCREEN ====================
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../../models/lesson.dart';
import '../../services/progress_service.dart';

class LessonViewerScreen extends StatefulWidget {
  final Lesson lesson;
  final String moduleTitle;

  const LessonViewerScreen({
    Key? key,
    required this.lesson,
    required this.moduleTitle,
  }) : super(key: key);

  @override
  State<LessonViewerScreen> createState() => _LessonViewerScreenState();
}

class _LessonViewerScreenState extends State<LessonViewerScreen> {
  bool _isCompleted = false;
  int _timeSpent = 0;
  final _stopwatch = Stopwatch();
  bool _showVideoPlayer = false;
  VideoPlayerController? _videoController;
  bool _isVideoLoading = false;

  @override
  void initState() {
    super.initState();
    _loadProgress();
    _stopwatch.start();
  }

  @override
  void dispose() {
    _stopwatch.stop();
    //_saveProgress();
    _videoController?.dispose();
    super.dispose();
  }

  Future<void> _loadProgress() async {
    try {
      final progress = await ProgressService.getLessonProgress(widget.lesson.id);
      if (progress != null) {
        setState(() {
          _isCompleted = progress.completed;
          _timeSpent = progress.timeSpentMinutes;
        });
      }
    } catch (e) {
      debugPrint('Error loading progress: $e');
    }
  }

  Future<void> _saveProgress() async {
    final minutes = (_stopwatch.elapsedMilliseconds / 60000).ceil();
    try {
      await ProgressService.updateLessonProgress(
        widget.lesson.id,
        completed: _isCompleted,
        timeSpent: minutes,
      );
    } catch (e) {
      debugPrint('Error saving progress: $e');
    }
  }

  //Future<void> _markAsComplete() async {
   // setState(() => _isCompleted = true);
   // await _saveProgress();
   // if (mounted) {
    //  ScaffoldMessenger.of(context).showSnackBar(
     //   const SnackBar(
      //    content: Text('Lesson marked as complete!'),
      //    backgroundColor: Colors.green,
       // ),
     // );
   // }
  //}

  Future<void> _playVideo() async {
  final videoUrl = widget.lesson.videoUrl?.trim();

  if (videoUrl == null || videoUrl.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('No video available')),
    );
    return;
  }

  setState(() => _isVideoLoading = true);

  try {
    _videoController = VideoPlayerController.networkUrl(Uri.parse(videoUrl));
    await _videoController!.initialize();

    // 🔥 LISTEN FOR VIDEO END
    _videoController!.addListener(() async {
      final controller = _videoController!;
      if (controller.value.position >= controller.value.duration &&
          !_isCompleted) {
        await _onVideoCompleted();
      }
    });

    setState(() {
      _isVideoLoading = false;
      _showVideoPlayer = true;
    });

    _videoController!.play();
  } catch (e) {
    debugPrint('Error loading video: $e');
    setState(() => _isVideoLoading = false);
  }
}


Future<void> _onVideoCompleted() async {
  if (_isCompleted) return; 
  _videoController?.pause();

  setState(() {
    _isCompleted = true;
  });

  final minutes = (_stopwatch.elapsedMilliseconds / 60000).ceil();

  await ProgressService.updateLessonProgress(
    widget.lesson.id,
    completed: true,
    timeSpent: minutes,
  );

  if (!mounted) return;

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Lesson completed 🎉'),
      backgroundColor: Colors.green,
    ),
  );
}

  void _closeVideoPlayer() {
    _videoController?.pause();
    _videoController?.dispose();
    setState(() {
      _showVideoPlayer = false;
      _videoController = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Full-screen video player
    if (_showVideoPlayer && _videoController != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          leading: IconButton(
            icon: const Icon(Icons.close, color: Colors.white),
            onPressed: _closeVideoPlayer,
          ),
          title: Text(
            widget.lesson.title,
            style: const TextStyle(color: Colors.white),
          ),
        ),
        body: Center(
          child: AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: Stack(
              alignment: Alignment.center,
              children: [
                VideoPlayer(_videoController!),
                // Play/Pause overlay
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_videoController!.value.isPlaying) {
                        _videoController!.pause();
                      } else {
                        _videoController!.play();
                      }
                    });
                  },
                  child: Container(
                    color: Colors.transparent,
                    child: Center(
                      child: Icon(
                        _videoController!.value.isPlaying
                            ? Icons.pause_circle_outline
                            : Icons.play_circle_outline,
                        color: Colors.white.withOpacity(0.7),
                        size: 80,
                      ),
                    ),
                  ),
                ),
                // Video controls at bottom
                Positioned(
                  bottom: 0,
                  left: 0,
                  right: 0,
                  child: Container(
                    color: Colors.black.withOpacity(0.7),
                    padding: const EdgeInsets.all(8),
                    child: VideoProgressIndicator(
                      _videoController!,
                      allowScrubbing: true,
                      colors: const VideoProgressColors(
                        playedColor: Colors.red,
                        bufferedColor: Colors.grey,
                        backgroundColor: Colors.white24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    // Normal lesson view
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Module and lesson info
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.folder, color: Colors.blue[700]),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.moduleTitle,
                          style: TextStyle(
                            color: Colors.blue[700],
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          widget.lesson.title,
                          style: const TextStyle(fontSize: 18),
                        ),
                      ],
                    ),
                  ),
                  if (_isCompleted)
                    const Icon(Icons.check_circle, color: Colors.green, size: 32),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Video section
            if (widget.lesson.videoUrl != null && widget.lesson.videoUrl!.isNotEmpty)
              Column(
                children: [
                  Container(
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 5),
                        ),
                      ],
                    ),
                    child: InkWell(
                      onTap: _isVideoLoading ? null : _playVideo,
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        height: 200,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black87,
                              Colors.black.withOpacity(0.6),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Center(
                          child: _isVideoLoading
                              ? const CircularProgressIndicator(
                                  color: Colors.white,
                                )
                              : Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: Colors.red,
                                        shape: BoxShape.circle,
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.red.withOpacity(0.5),
                                            blurRadius: 20,
                                            spreadRadius: 5,
                                          ),
                                        ],
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow,
                                        size: 48,
                                        color: Colors.white,
                                      ),
                                    ),
                                    const SizedBox(height: 16),
                                    const Text(
                                      'Watch Video Lesson',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 16,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.white.withOpacity(0.2),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.play_circle_filled,
                                            color: Colors.white,
                                            size: 16,
                                          ),
                                          SizedBox(width: 8),
                                          Text(
                                            'Tap to play',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),

            // Lesson content
            const Text(
              'Lesson Content',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              widget.lesson.content,
              style: const TextStyle(fontSize: 16, height: 1.6),
            ),

            const SizedBox(height: 32),

            // Action buttons
           
              if (_isCompleted)
  Container(
    width: double.infinity,
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: Colors.green.withOpacity(0.1),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.green),
    ),
    child: const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.check_circle, color: Colors.green),
        SizedBox(width: 12),
        Text(
          'Lesson Completed',
          style: TextStyle(
            color: Colors.green,
            fontWeight: FontWeight.bold,
            fontSize: 16,
          ),
        ),
      ],
    ),
  ),

          ],
        ),
      ),
    );
  }
}