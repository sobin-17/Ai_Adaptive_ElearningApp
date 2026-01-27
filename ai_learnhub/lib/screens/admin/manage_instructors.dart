import 'dart:convert';
import 'package:ai_learnhub/config.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../../config/api_config.dart';

class ManageInstructors extends StatefulWidget {
  const ManageInstructors({Key? key}) : super(key: key);

  @override
  State<ManageInstructors> createState() => _ManageInstructorsState();
}

class _ManageInstructorsState extends State<ManageInstructors> {
  bool loading = true;
  List instructors = [];
  List filtered = [];
  final TextEditingController _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    fetchInstructors();
    _search.addListener(_filter);
  }

  Future<void> fetchInstructors() async {
    setState(() => loading = true);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    final res = await http.get(
      Uri.parse('${ApiConfig.baseUrl}/api/admin/instructors/'),
      headers: {'Authorization': 'Token $token'},
    );

    if (res.statusCode == 200) {
      instructors = jsonDecode(res.body);
      filtered = instructors;
    }

    setState(() => loading = false);
  }

  void _filter() {
    final q = _search.text.toLowerCase();
    setState(() {
      filtered = instructors.where((i) {
        return i['email'].toLowerCase().contains(q) ||
            (i['name'] ?? '').toLowerCase().contains(q);
      }).toList();
    });
  }

  Future<void> _toggleStatus(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    await http.patch(
      Uri.parse('${ApiConfig.baseUrl}/api/admin/instructors/$id/'),
      headers: {'Authorization': 'Token $token'},
    );

    fetchInstructors();
  }

  Future<void> _deleteInstructor(int id) async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');

    await http.delete(
      Uri.parse('${ApiConfig.baseUrl}/api/admin/instructors/$id/'),
      headers: {'Authorization': 'Token $token'},
    );

    fetchInstructors();
  }

  void _confirmDelete(int id) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Instructor'),
        content: const Text('This action cannot be undone. Continue?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () {
              Navigator.pop(context);
              _deleteInstructor(id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text('Manage Instructors'),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                _searchBar(),
                Expanded(
                  child: RefreshIndicator(
                    onRefresh: fetchInstructors,
                    child: filtered.isEmpty
                        ? const Center(child: Text('No instructors found'))
                        : ListView.builder(
                            padding: const EdgeInsets.all(12),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              return _InstructorCard(
                                instructor: filtered[i],
                                onToggle: () =>
                                    _toggleStatus(filtered[i]['id']),
                                onDelete: () =>
                                    _confirmDelete(filtered[i]['id']),
                              );
                            },
                          ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.all(12),
      child: TextField(
        controller: _search,
        decoration: InputDecoration(
          hintText: 'Search instructor',
          prefixIcon: const Icon(Icons.search),
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }
}

class _InstructorCard extends StatelessWidget {
  final Map instructor;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _InstructorCard({
    required this.instructor,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final bool active = instructor['is_active'];

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              radius: 22,
              backgroundColor:
                  Theme.of(context).primaryColor.withOpacity(0.1),
              child: const Icon(Icons.school),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    instructor['email'],
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    instructor['name'] ?? '—',
                    style: TextStyle(color: Colors.grey[600]),
                  ),
                ],
              ),
            ),
            Column(
              children: [
                _StatusBadge(active: active),
                const SizedBox(height: 8),
                IconButton(
                  icon: const Icon(Icons.block, color: Colors.orange),
                  onPressed: onToggle,
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: onDelete,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final bool active;

  const _StatusBadge({required this.active});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: active ? Colors.green.shade100 : Colors.red.shade100,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        active ? 'ACTIVE' : 'BLOCKED',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: active ? Colors.green : Colors.red,
        ),
      ),
    );
  }
}
