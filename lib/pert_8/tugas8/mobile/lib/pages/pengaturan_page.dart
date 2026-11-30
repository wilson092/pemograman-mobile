import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/api_config.dart';
import '../state/pengaturan.dart';

class PengaturanPage extends StatelessWidget {
  const PengaturanPage({super.key});

  void _tampilkanDialogTarget(
    BuildContext context,
    PengaturanProvider pengaturan,
  ) {
    final targetController = TextEditingController(
      text: pengaturan.targetTabungan.toString(),
    );

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Atur Target Tabungan'),
          content: TextField(
            controller: targetController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'Nominal Target (Rp)',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                final val = int.tryParse(targetController.text.trim()) ?? 20000;
                pengaturan.setTargetTabungan(val);
                Navigator.pop(dialogContext);
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  void _tampilkanDialogApiUrl(
    BuildContext context,
    PengaturanProvider pengaturan,
  ) {
    final formKey = GlobalKey<FormState>();
    final urlController = TextEditingController(text: pengaturan.savedApiUrl);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('Alamat API Server'),
          content: Form(
            key: formKey,
            child: TextFormField(
              controller: urlController,
              keyboardType: TextInputType.url,
              decoration: const InputDecoration(
                labelText: 'URL Backend FastAPI',
                hintText: 'http://10.0.2.2:8000',
                helperText: 'Emulator: 10.0.2.2:8000 | HP fisik: IP laptop',
                border: OutlineInputBorder(),
              ),
              validator: validasiUrlApi,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () async {
                await pengaturan.resetApiUrl();
                if (dialogContext.mounted) Navigator.pop(dialogContext);
              },
              child: const Text('Default'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) return;
                await pengaturan.setApiUrl(urlController.text);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Alamat API: ${pengaturan.savedApiUrl}'),
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final pengaturan = context.watch<PengaturanProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Pengaturan TabungKu')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          SwitchListTile(
            title: const Text('Mode Gelap (Dark Mode)'),
            value: pengaturan.isDarkMode,
            onChanged: (val) => pengaturan.setDarkMode(val),
          ),
          const Divider(),
          ListTile(
            title: const Text('Warna Tema'),
            trailing: DropdownButton<String>(
              value: pengaturan.warnaTema,
              items: ['Indigo', 'Blue', 'Green', 'Teal', 'Purple', 'Orange']
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (val) {
                if (val != null) pengaturan.setWarnaTema(val);
              },
            ),
          ),
          const Divider(),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Target Tabungan Harian', style: TextStyle(fontSize: 16)),
                ElevatedButton(
                  onPressed: () => _tampilkanDialogTarget(context, pengaturan),
                  child: Text('Rp ${pengaturan.targetTabungan}'),
                ),
              ],
            ),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.link),
            title: const Text('Alamat API Server'),
            subtitle: Text(pengaturan.savedApiUrl),
            trailing: const Icon(Icons.edit),
            onTap: () => _tampilkanDialogApiUrl(context, pengaturan),
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.dns),
            title: const Text('Status Server'),
            subtitle: const Text('Periksa koneksi API & database MySQL'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pushNamed(context, '/status'),
          ),
        ],
      ),
    );
  }
}
