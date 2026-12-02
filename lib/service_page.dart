import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_login/login_page.dart';

class ServicePage extends StatefulWidget {
  const ServicePage({super.key});

  @override
  State<ServicePage> createState() => _ServicePageState();
}

class _ServicePageState extends State<ServicePage> {
  final DatabaseReference serviceRef = FirebaseDatabase.instance.ref().child(
    "services",
  );
  final Map<String, IconData> iconOptions = {
    "Car Rental": Icons.car_rental,
    "Support": Icons.support_agent,
    "Pickup/Drop": Icons.location_on,
    "Payment": Icons.payment,
    "Other": Icons.miscellaneous_services,
  };

  Future<void> _logout() async {
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Our Services"),
        backgroundColor: Colors.orangeAccent,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout, color: Colors.white),
            tooltip: "Logout",
            onPressed: _logout,
          ),
        ],
      ),

      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add),
        onPressed: () {
          _openServiceForm(context);
        },
      ),

      body: StreamBuilder(
        stream: serviceRef.onValue,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text("Error loading services"));
          }

          if (!snapshot.hasData || snapshot.data?.snapshot.value == null) {
            return const Center(child: Text("No services available"));
          }

          final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          final items = data.values.toList();

          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 20),
            itemBuilder: (context, index) {
              final service = items[index];
              return _serviceCard(
                service["id"],
                service["iconName"] ?? "Other",
                service["title"],
                service["subtitle"],
              );
            },
          );
        },
      ),
    );
  }

  Widget _serviceCard(
    String id,
    String iconName,
    String title,
    String subtitle,
  ) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(
              iconOptions[iconName] ?? Icons.miscellaneous_services,
              size: 40,
              color: Colors.orangeAccent[100],
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(subtitle, style: const TextStyle(fontSize: 14)),
                ],
              ),
            ),
            Column(
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.green),
                  onPressed: () {
                    _openServiceForm(
                      context,
                      id: id,
                      title: title,
                      subtitle: subtitle,
                      iconName: iconName,
                    );
                  },
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteService(id, title),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _openServiceForm(
    BuildContext context, {
    String? id,
    String? title,
    String? subtitle,
    String? iconName,
  }) {
    final titleController = TextEditingController(text: title);
    final subtitleController = TextEditingController(text: subtitle);
    String selectedIconName = iconName ?? iconOptions.keys.first;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(id == null ? "Add Service" : "Edit Service"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: titleController,
              decoration: const InputDecoration(labelText: "Title"),
            ),
            TextField(
              controller: subtitleController,
              decoration: const InputDecoration(labelText: "Subtitle"),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: selectedIconName,
              decoration: const InputDecoration(labelText: "Select Icon"),
              items: iconOptions.keys
                  .map(
                    (name) => DropdownMenuItem(
                      value: name,
                      child: Row(
                        children: [
                          Icon(iconOptions[name], color: Colors.orange),
                          const SizedBox(width: 10),
                          Text(name),
                        ],
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (value) {
                if (value != null) {
                  selectedIconName = value;
                }
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            child: const Text("Cancel"),
            onPressed: () => Navigator.pop(context),
          ),
          ElevatedButton(
            onPressed: () {
              final sid =
                  id ?? DateTime.now().millisecondsSinceEpoch.toString();
              final serviceData = {
                "id": sid,
                "title": titleController.text,
                "subtitle": subtitleController.text,
                "iconName": selectedIconName,
              };

              serviceRef.child(sid).set(serviceData);
              Navigator.pop(context);
            },
            child: Text(id == null ? "Add" : "Update"),
          ),
        ],
      ),
    );
  }

  void _deleteService(String id, String title) async {
    final bool? shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Confirm Delete"),
        content: Text('Are you sure you want to delete "$title"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text("Delete")
          )
        ],
      )
    );
    if (shouldDelete == true) {
      await serviceRef.child(id).remove();
    }
  }
}
