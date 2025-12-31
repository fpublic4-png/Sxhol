import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:developer' as developer;
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

class ChapterDetailsPage extends StatefulWidget {
  final String subject;
  final String chapter;
  final String studentClass;

  const ChapterDetailsPage({
    super.key,
    required this.subject,
    required this.chapter,
    required this.studentClass,
  });

  @override
  State<ChapterDetailsPage> createState() => _ChapterDetailsPageState();
}

class _ChapterDetailsPageState extends State<ChapterDetailsPage> {
  int _selectedTabIndex = 0;
  bool _isLoading = true;
  String? _error;

  List<QueryDocumentSnapshot> _lectures = [];
  List<QueryDocumentSnapshot> _notes = [];
  List<QueryDocumentSnapshot> _practiceQuestions = [];

  String get studentClassNumber => widget.studentClass.split('-')[0];

  @override
  void initState() {
    super.initState();
    _fetchAllData();
  }

  Future<void> _fetchAllData() async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // 1. Fetch all lectures for the chapter using the chapter name
      final lecturesSnapshot = await FirebaseFirestore.instance
          .collection('lectures')
          .where('chapter', isEqualTo: widget.chapter)
          .get();

      // 2. Filter lectures on the client-side
      final lectures = lecturesSnapshot.docs
          .where((doc) => doc['class'] == studentClassNumber)
          .toList();

      // 3. Fetch all study materials for the chapter using the chapter name
      final studyMaterialSnapshot = await FirebaseFirestore.instance
          .collection('study_material')
          .where('chapter', isEqualTo: widget.chapter)
          .get();

      // 4. Filter materials on the client-side
      final notes = studyMaterialSnapshot.docs
          .where((doc) => doc['type'] == 'notes' && doc['class'] == studentClassNumber)
          .toList();
      final practiceQuestions = studyMaterialSnapshot.docs
          .where((doc) => doc['type'] == 'practice question' && doc['class'] == studentClassNumber)
          .toList();

      if (mounted) {
        setState(() {
          _lectures = lectures;
          _notes = notes;
          _practiceQuestions = practiceQuestions;
          _isLoading = false;
        });
      }
    } catch (e, s) {
      developer.log(
        'Error fetching chapter details',
        name: 'sai_learn.app',
        error: e,
        stackTrace: s,
      );
      if (mounted) {
        setState(() {
          _error = 'An error occurred while fetching data. Please try again.';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.subject, style: TextStyle(color: Colors.grey[600], fontSize: 16)),
            Text(widget.chapter, style: const TextStyle(color: Colors.black, fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildCustomTabBar(),
          Expanded(child: _buildContent()),
        ],
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Colors.red, fontSize: 16),
          ),
        ),
      );
    }
    
    return IndexedStack(
      index: _selectedTabIndex,
      children: [
        _buildLecturesList(),
        _buildNotesList(),
        _buildPracticeQuestionsList(),
      ],
    );
  }

  Widget _buildCustomTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withAlpha(51), // withOpacity(0.2)
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildTabItem(index: 0, icon: Icons.videocam_outlined, label: 'Lectures', count: _lectures.length),
          _buildTabItem(index: 1, icon: Icons.notes_outlined, label: 'Notes', count: _notes.length),
          _buildTabItem(index: 2, icon: Icons.question_answer_outlined, label: 'Practice', count: _practiceQuestions.length),
        ],
      ),
    );
  }

  Widget _buildTabItem({required int index, required IconData icon, required String label, required int count}) {
    bool isSelected = _selectedTabIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedTabIndex = index;
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: isSelected ? Theme.of(context).primaryColor.withAlpha(26) : Colors.transparent, // withOpacity(0.1)
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isSelected ? Theme.of(context).primaryColor : Colors.grey[600]),
              const SizedBox(width: 8),
              Text(
                '$label ($count)',
                style: TextStyle(
                  color: isSelected ? Theme.of(context).primaryColor : Colors.grey[600],
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLecturesList() {
    if (_lectures.isEmpty) {
      return _buildEmptyView(Icons.videocam_off_outlined, 'No lectures found for this chapter.');
    }
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      itemCount: _lectures.length,
      itemBuilder: (context, index) {
        final doc = _lectures[index];
        final data = doc.data() as Map<String, dynamic>;
        final videoUrl = data['videoUrl'] as String?;

        if (videoUrl == null || videoUrl.isEmpty) {
          return Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              elevation: 2,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                title: Text(data['title'] ?? 'No Title'),
                subtitle: const Text('Video is not available for this lecture.'),
                leading: const Icon(Icons.error_outline, color: Colors.red),
              ));
        }

        return LecturePlayerCard(
          title: data['title'] ?? 'No Title',
          videoUrl: videoUrl,
        );
      },
    );
  }

  Widget _buildNotesList() {
    if (_notes.isEmpty) {
      return _buildEmptyView(Icons.description_outlined, 'No notes found for this chapter.');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8),
      itemCount: _notes.length,
      itemBuilder: (context, index) {
        final doc = _notes[index];
        final data = doc.data() as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withAlpha(26), // withOpacity(0.1)
              child: Icon(Icons.picture_as_pdf_rounded, color: Theme.of(context).primaryColor),
            ),
            title: Text(data['title'] ?? 'No Title', style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () async {
              final url = data['content'];
               if (url != null) {
                  final uri = Uri.parse(url);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  } else {
                     if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open notes')));
                  }
              } else {
                 if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open notes')));
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildPracticeQuestionsList() {
    if (_practiceQuestions.isEmpty) {
      return _buildEmptyView(Icons.quiz_outlined, 'No practice questions found for this chapter.');
    }
    return ListView.builder(
      padding: const EdgeInsets.only(top: 8),
      itemCount: _practiceQuestions.length,
      itemBuilder: (context, index) {
        final doc = _practiceQuestions[index];
        final data = doc.data() as Map<String, dynamic>;
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          elevation: 2,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: Theme.of(context).primaryColor.withAlpha(26), // withOpacity(0.1)
              child: Icon(Icons.help_outline_rounded, color: Theme.of(context).primaryColor),
            ),
            title: Text(data['title'] ?? 'No Question', style: const TextStyle(fontWeight: FontWeight.bold)),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            onTap: () async {
              final url = data['content'];
               if (url != null) {
                  final uri = Uri.parse(url);
                  if (await canLaunchUrl(uri)) {
                    await launchUrl(uri);
                  } else {
                    if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open practice questions')));
                  }
              } else {
                 if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open practice questions')));
              }
            },
          ),
        );
      },
    );
  }

  Widget _buildEmptyView(IconData icon, String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey[500], fontSize: 16)),
        ],
      ),
    );
  }
}

class LecturePlayerCard extends StatefulWidget {
  final String title;
  final String videoUrl;

  const LecturePlayerCard({
    super.key,
    required this.title,
    required this.videoUrl,
  });

  @override
  State<LecturePlayerCard> createState() => _LecturePlayerCardState();
}

class _LecturePlayerCardState extends State<LecturePlayerCard> {
  late final YoutubePlayerController _controller;
  bool _isValidPlayer = false;

  @override
  void initState() {
    super.initState();
    final videoId = YoutubePlayer.convertUrlToId(widget.videoUrl);
    if (videoId != null) {
      _controller = YoutubePlayerController(
        initialVideoId: videoId,
        flags: const YoutubePlayerFlags(
          autoPlay: false,
          mute: false,
          captionLanguage: 'en',
        ),
      );
      _isValidPlayer = true;
    }
  }

  @override
  void dispose() {
    if (_isValidPlayer) {
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_isValidPlayer) {
      return Card(
        margin: const EdgeInsets.symmetric(vertical: 8),
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          title: Text(widget.title),
          subtitle: const Text('Invalid video link provided.'),
          leading: const Icon(Icons.error_outline, color: Colors.red),
        ),
      );
    }
    
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          YoutubePlayer(
            controller: _controller,
            showVideoProgressIndicator: true,
            progressIndicatorColor: Theme.of(context).primaryColor,
            progressColors: ProgressBarColors(
              playedColor: Theme.of(context).primaryColor,
              handleColor: Theme.of(context).primaryColor,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Text(
              widget.title,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
          ),
        ],
      ),
    );
  }
}