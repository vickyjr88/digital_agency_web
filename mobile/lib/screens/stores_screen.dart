import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../models/store.dart';
import '../widgets/common.dart';
import 'store_screen.dart';

/// Every store selling on Volt254.
class StoresScreen extends StatefulWidget {
  const StoresScreen({super.key});
  @override
  State<StoresScreen> createState() => _StoresScreenState();
}

class _StoresScreenState extends State<StoresScreen> {
  late final ApiClient api = context.read<ApiClient>();
  List<Store>? _stores;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final stores = await api.stores();
      stores.sort((a, b) => (b.productCount ?? 0).compareTo(a.productCount ?? 0));
      if (mounted) {
        setState(() {
          _stores = stores;
          _error = null;
        });
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final stores = _stores;
    return Scaffold(
      appBar: AppBar(title: const Text('Stores')),
      body: RefreshIndicator(
        onRefresh: _load,
        child: stores == null
            ? (_error != null
                ? ListView(children: [
                    SizedBox(
                      height: 480,
                      child: MessageView(icon: Icons.wifi_off, title: 'The stores did not load', body: _error, action: 'Try again', onAction: _load),
                    ),
                  ])
                : const Center(child: CircularProgressIndicator()))
            : ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: stores.length,
                separatorBuilder: (_, _) => const Divider(height: 1, indent: 76),
                itemBuilder: (context, i) {
                  final s = stores[i];
                  return ListTile(
                    leading: CircleAvatar(
                      radius: 24,
                      backgroundColor: VoltColors.ink,
                      foregroundColor: VoltColors.volt,
                      child: Text(s.name.isEmpty ? '?' : s.name[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                    title: Text(s.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                    subtitle: Text(
                      [
                        '${s.productCount ?? 0} ${s.productCount == 1 ? 'product' : 'products'}',
                        if (s.category != null) s.category!,
                        if (s.location != null) s.location!,
                      ].join(' · '),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall,
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => StoreScreen.open(context, s.key, name: s.name),
                  );
                },
              ),
      ),
    );
  }
}
