import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'chapter_details_page.dart';

class ChapterListPage extends StatefulWidget {
  final String subject;
  final String studentClass;
  final String studentSection;

  const ChapterListPage({
    super.key,
    required this.subject,
    required this.studentClass,
    required this.studentSection,
  });

  @override
  State<ChapterListPage> createState() => _ChapterListPageState();
}

class _ChapterListPageState extends State<ChapterListPage> {
  late Stream<QuerySnapshot> _chaptersStream;
  late FirebaseFirestore _firestore;

  @override
  void initState() {
    super.initState();
    _firestore = FirebaseFirestore.instance;
    _chaptersStream = _firestore
        .collection('chapters')
        .where('subject', isEqualTo: widget.subject.toLowerCase())
        .where('class', isEqualTo: widget.studentClass)
        .where('section', isEqualTo: widget.studentSection)
        .snapshots(); // Use snapshots() to get a real-time stream without ordering
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.subject,
          style: const TextStyle(
            color: Colors.black,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _chaptersStream,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(Colors.green),
              ),
            );
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.search_off, size: 80, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    'No chapters found for your section.',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  Text(
                    'Class: ${widget.studentClass} - ${widget.studentSection}',
                    style: Theme.of(context).textTheme.bodySmall,
                  )
                ],
              ),
            );
          }

          final chapters = snapshot.data!.docs;

          // Manually sort the list of chapters based on the 'order' field
          chapters.sort((a, b) {
            final aData = a.data() as Map<String, dynamic>?;
            final bData = b.data() as Map<String, dynamic>?;
            final aOrder = aData?['order'] as num? ?? 0;
            final bOrder = bData?['order'] as num? ?? 0;
            return aOrder.compareTo(bOrder);
          });

          return ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              final chapterData = chapter.data() as Map<String, dynamic>?;
              final chapterName =
                  chapterData?['name'] as String? ?? 'Unnamed Chapter';

              return InkWell(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => ChapterDetailsPage(
                        subject: widget.subject,
                        chapter: chapterName,
                        studentClass:
                            '${widget.studentClass}-${widget.studentSection}',
                      ),
                    ),
                  );
                },
                child: Card(
                  elevation: 1,
                  margin: const EdgeInsets.symmetric(vertical: 8.0),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  color: Colors.white,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.green.withAlpha(25),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.library_books,
                            color: Colors.green,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                chapterName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Notes & questions available inside.',
                                style: TextStyle(
                                  color: Colors.grey[600],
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
              );
            },
          );
        },
      ),
    );
  }
}
