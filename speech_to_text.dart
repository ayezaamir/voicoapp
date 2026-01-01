import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:avatar_glow/avatar_glow.dart';
import 'package:shared_preferences/shared_preferences.dart';
class SpeechScreen extends StatefulWidget {
  final bool isDarkMode;
  final Function(bool)? onThemeChanged;

  const SpeechScreen({super.key, this.isDarkMode = false, this.onThemeChanged});

  @override
  State<SpeechScreen> createState() => _SpeechScreenState();
}

class _SpeechScreenState extends State<SpeechScreen> {
  late stt.SpeechToText _speech;
  bool _isListening = false;
  String _text = 'Press the mic and start speaking';
  late bool _isDarkMode;

  @override
  void initState() {
    super.initState();
    _speech = stt.SpeechToText();
    _isDarkMode = widget.isDarkMode;
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(onResult: (result) {
          setState(() => _text = result.recognizedWords);
        });
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Voice Recorder'),
        actions: [
          IconButton(
            icon: const Icon(Icons.description_outlined),
            tooltip: 'Saved Notes',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SaveNoteScreen(text: _text),
                ),
              );
            },
          ),
          Switch(
            value: _isDarkMode,
            onChanged: (val) {
              setState(() => _isDarkMode = val);
              widget.onThemeChanged?.call(val);
            },
            activeColor: Colors.white,
          ),
        ],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: AvatarGlow(
        animate: _isListening,
        glowColor: Colors.blue,
        child: FloatingActionButton(
          onPressed: _listen,
          child: Icon(_isListening ? Icons.mic : Icons.mic_none,color: Colors.white,),
        ),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          child: Text(
            _text,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 18),
          ),
        ),
      ),
    );
  }
}
class SaveNoteScreen extends StatefulWidget {
  final String text;
  const SaveNoteScreen({super.key, required this.text});
  @override
  State<SaveNoteScreen> createState() => _SaveNoteScreenState();
}
class _SaveNoteScreenState extends State<SaveNoteScreen> {
  List<Map<String, dynamic>> _notes = [];
  List<Map<String, dynamic>> _filteredNotes = [];
  TextEditingController _searchController = TextEditingController();
  @override
  void initState() {
    super.initState();
    _loadNotes();
    _searchController.addListener(_filterNotes);
  }
  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotes() async {
    final prefs = await SharedPreferences.getInstance();
    final data = prefs.getString('notes');
    if (data != null) {
      setState(() {
        _notes = List<Map<String, dynamic>>.from(jsonDecode(data));
        _filteredNotes = _notes;
      });
    }
  }

  void _filterNotes() {
    String query = _searchController.text.toLowerCase();
    setState(() {
      _filteredNotes = _notes.where((note) {
        final title = note['title'].toString().toLowerCase();
        final content = note['content'].toString().toLowerCase();
        final time = note['time'].toString().toLowerCase();
        return title.contains(query) ||
            content.contains(query) ||
            time.contains(query);
      }).toList();
    });
  }

  Future<void> _saveNote() async {
    if (widget.text.trim().isEmpty) return;

    final prefs = await SharedPreferences.getInstance();

    final note = {
      "title": widget.text.split(' ').take(4).join(' '),
      "content": widget.text,
      "time": DateTime.now().toString(),
    };

    _notes.add(note);
    await prefs.setString('notes', jsonEncode(_notes));

    _loadNotes();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Note Saved Successfully')),
    );
  }

  Future<void> _deleteNote(int index) async {
    final prefs = await SharedPreferences.getInstance();
    _notes.removeAt(index);
    await prefs.setString('notes', jsonEncode(_notes));
    _loadNotes();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Note Deleted')),
    );
  }

  Future<void> _editNoteDialog(int index) async {
    TextEditingController _editController =
    TextEditingController(text: _notes[index]['content']);
    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Note'),
          content: TextField(
            controller: _editController,
            maxLines: 5,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                _notes[index]['content'] = _editController.text;
                _notes[index]['title'] =
                    _editController.text.split(' ').take(4).join(' ');
                _notes[index]['time'] = DateTime.now().toString();
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('notes', jsonEncode(_notes));
                _loadNotes();
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Note Updated')),
                );
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final textColor = Theme.of(context).textTheme.bodyMedium?.color;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Notes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Save Current Note',
            onPressed: _saveNote,
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              widget.text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontSize: 18),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              controller: _searchController,
              style: TextStyle(color: textColor),
              decoration: InputDecoration(
                hintText: 'Search notes by keyword or date',
                hintStyle: TextStyle(color: textColor?.withOpacity(0.5)),
                prefixIcon: Icon(Icons.search, color: textColor),
                border: const OutlineInputBorder(),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: _filteredNotes.isEmpty
                ? Center(
              child: Text(
                'No notes found',
                style: TextStyle(color: textColor),
              ),
            )
                : ListView.builder(
              itemCount: _filteredNotes.length,
              itemBuilder: (context, index) {
                final note = _filteredNotes[index];
                int originalIndex = _notes.indexOf(_filteredNotes[index]);
                return ListTile(
                  leading: Icon(Icons.note, color: textColor),
                  title: Text(note['title'], style: TextStyle(color: textColor)),
                  subtitle: Text(note['time'], style: TextStyle(color: textColor)),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.edit, color: textColor),
                        onPressed: () => _editNoteDialog(originalIndex),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete, color: textColor),
                        onPressed: () => _deleteNote(originalIndex),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
