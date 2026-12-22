import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

/// Displays the bundled `assets/CHANGELOG.md` inside the app.
class WhatsNewScreen extends StatelessWidget {
  const WhatsNewScreen({super.key});

  Future<String> _loadChangelog() =>
      rootBundle.loadString('assets/CHANGELOG.md');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text("What's new")),
      body: FutureBuilder<String>(
        future: _loadChangelog(),
        builder: (BuildContext context, AsyncSnapshot<String> snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text('Could not load changelog.'));
          }
          return Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: <Widget>[
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: SelectableText(
                        snapshot.data!,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          height: 1.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
