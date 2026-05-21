import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:audioplayers/audioplayers.dart';

void main() {
  runApp(const DictionaryApp());
}

class DictionaryApp extends StatelessWidget {
  const DictionaryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.deepPurple),
      home: const DictionaryHome(),
    );
  }
}

class DictionaryHome extends StatefulWidget {
  const DictionaryHome({super.key});

  @override
  State<DictionaryHome> createState() => _DictionaryHomeState();
}

class _DictionaryHomeState extends State<DictionaryHome> {
  final TextEditingController controller = TextEditingController();
  final AudioPlayer player = AudioPlayer();

  String word = "";
  String definition = "";
  String audioUrl = "";
  bool loading = false;

  @override
  void initState() {
    super.initState();
    fetchRandomWord();
  }

  // 🎲 RANDOM WORD
  Future<void> fetchRandomWord() async {
    try {
      final res = await http.get(
        Uri.parse("https://random-word-api.herokuapp.com/word"),
      );

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        fetchWord(data[0]);
      }
    } catch (e) {
      setState(() {
        word = "Error";
        definition = "Failed to load random word";
      });
    }
  }

  // 🔊 AUDIO BUILDER
  String buildAudioUrl(String audio) {
    String subdir;

    if (audio.startsWith("bix")) {
      subdir = "bix";
    } else if (audio.startsWith("gg")) {
      subdir = "gg";
    } else if (RegExp(r'^[0-9]').hasMatch(audio)) {
      subdir = "number";
    } else {
      subdir = audio[0];
    }

    return "https://media.merriam-webster.com/audio/prons/en/us/mp3/$subdir/$audio.mp3";
  }

  // 📖 FETCH WORD
  Future<void> fetchWord(String inputWord) async {
    setState(() => loading = true);

    try {
      final url = Uri.parse(
        "https://api.dictionaryapi.dev/api/v2/entries/en/$inputWord",
      );

      final res = await http.get(url);

      if (res.statusCode == 200) {
        final data = json.decode(res.body);
        final entry = data[0];

        String foundAudio = "";

        if (entry["phonetics"] != null) {
          for (var p in entry["phonetics"]) {
            if (p["audio"] != null && p["audio"] != "") {
              foundAudio = p["audio"];
              break;
            }
          }
        }

        setState(() {
          word = entry["word"] ?? "";

          definition =
              entry["meanings"]?[0]?["definitions"]?[0]?["definition"] ??
              "No definition found";

          audioUrl = foundAudio.isNotEmpty
              ? buildAudioUrl(foundAudio.split("/").last)
              : "";
        });
      } else {
        setState(() {
          word = inputWord;
          definition = "Word not found";
          audioUrl = "";
        });
      }
    } catch (e) {
      setState(() {
        word = inputWord;
        definition = "Error fetching data";
        audioUrl = "";
      });
    }

    setState(() => loading = false);
  }

  // 🔊 PLAY AUDIO
  Future<void> playAudio() async {
    if (audioUrl.isNotEmpty) {
      await player.play(UrlSource(audioUrl));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Dictionary App"),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.shuffle),
            onPressed: fetchRandomWord,
          ),
        ],
      ),

      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple, Colors.purpleAccent],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),

        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              // 🔍 SEARCH BAR (WITH AUDIO INSIDE)
              TextField(
                controller: controller,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: "Enter word...",
                  hintStyle: const TextStyle(color: Colors.white70),
                  filled: true,
                  fillColor: Colors.white24,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),

                  prefixIcon: const Icon(Icons.search, color: Colors.white),

                  // 🔊 AUDIO + SEARCH INSIDE TEXT FIELD
                  suffixIcon: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.volume_up, color: Colors.white),
                        onPressed: playAudio,
                      ),
                      IconButton(
                        icon: const Icon(Icons.send, color: Colors.white),
                        onPressed: () {
                          fetchWord(controller.text.trim());
                        },
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),

              // 📦 RESULT CARD
              Expanded(
                child: Center(
                  child: loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : Card(
                          elevation: 10,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  word,
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),

                                const SizedBox(height: 10),

                                Text(
                                  definition,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 16),
                                ),
                              ],
                            ),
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
}
