import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/server_controller.dart';
import '../models/vpn_server.dart';
import '../widgets/server_tile.dart';
import '../widgets/sort_chips.dart';

/// Day 1 screen: browse free VPNGate servers. Connect is Day 2.
class ServerListScreen extends StatelessWidget {
  const ServerListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.find<ServerController>();
    return Scaffold(
      backgroundColor: const Color(0xFF0B1220),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B1220),
        title: const Text(
          'VPN',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: controller.loadServers,
            icon: const Icon(Icons.refresh, color: Colors.white),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
            child: TextField(
              onChanged: controller.setSearch,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Search country, hostname or IP',
                hintStyle: const TextStyle(color: Color(0xFF9AA5B1)),
                prefixIcon: const Icon(
                  Icons.search,
                  color: Color(0xFF9AA5B1),
                ),
                filled: true,
                fillColor: const Color(0xFF16213A),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),
          Obx(() {
            final sort = controller.sort.value;
            return SortChips(
              selected: sort,
              onSelected: controller.setSort,
            );
          }),
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(horizontal: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFF16213A),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Text(
              'Pick a server. Connect comes on Day 2.',
              style: TextStyle(color: Color(0xFF9AA5B1)),
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: Obx(() {
              final isLoading = controller.isLoading.value;
              final error = controller.errorMessage.value;
              final servers = controller.visibleServers;
              final favorites = controller.favorites.toSet();

              if (isLoading && servers.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }
              if (error.isNotEmpty && servers.isEmpty) {
                return _ErrorView(
                  message: error,
                  onRetry: controller.loadServers,
                );
              }
              if (servers.isEmpty) {
                return const Center(
                  child: Text(
                    'No servers match your search.',
                    style: TextStyle(color: Color(0xFF9AA5B1)),
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: controller.loadServers,
                child: ListView.builder(
                  itemCount: servers.length,
                  itemBuilder: (context, index) {
                    final server = servers[index];
                    return ServerTile(
                      server: server,
                      isFavorite: favorites.contains(server.hostname),
                      onFavorite: () =>
                          controller.toggleFavorite(server.hostname),
                      onTap: () => _showDetail(context, server),
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  void _showDetail(BuildContext context, VpnServer server) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF16213A),
        title: Text(
          server.country,
          style: const TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _DetailRow('Hostname', server.hostname),
            _DetailRow('IP', server.ip),
            _DetailRow('Ping', '${server.ping} ms'),
            _DetailRow('Speed', server.speedText),
            _DetailRow('Sessions', '${server.sessions}'),
            _DetailRow('Uptime', server.uptimeText),
            const SizedBox(height: 12),
            const Text(
              'Connect comes on Day 2.',
              style: TextStyle(color: Color(0xFF9AA5B1)),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(color: Color(0xFF9AA5B1)),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off,
              size: 48,
              color: Color(0xFF9AA5B1),
            ),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      ),
    );
  }
}
