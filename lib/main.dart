import 'package:flutter/material.dart';

import 'database/database_helper.dart';
import 'services/excel_export_service.dart';

void main() {
  runApp(const VillageSurveyApp());
}

class VillageSurveyApp extends StatelessWidget {
  const VillageSurveyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Village Survey',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF176B55)),
        scaffoldBackgroundColor: const Color(0xFFF6F8F7),
      ),
      home: const DashboardScreen(),
    );
  }
}

// -----------------------------------------------------------------------------
// Dashboard
// -----------------------------------------------------------------------------

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<Map<String, dynamic>> households = [];
  int totalHouseholds = 0;
  int totalMembers = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadData();
  }

  Future<void> loadData() async {
    try {
      final results = await Future.wait([
        DatabaseHelper.instance.getHouseholds(),
        DatabaseHelper.instance.getStatistics(),
      ]);

      if (!mounted) return;

      setState(() {
        households = results[0] as List<Map<String, dynamic>>;
        final stats = results[1] as Map<String, int>;
        totalHouseholds = stats['households'] ?? 0;
        totalMembers = stats['members'] ?? 0;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Unable to load data: $e')));
    }
  }

  Future<void> addHousehold() async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(builder: (_) => const HouseholdFormScreen()),
    );

    if (!mounted) return;

    await loadData();

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Household $result saved successfully.')),
      );
    }
  }

  Future<void> openHouseholdList() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const HouseholdListScreen()),
    );

    if (mounted) {
      await loadData();
    }
  }

  Future<void> openExportScreen() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ExportScreen()),
    );
  }

  Future<void> openHouseholdDetails(Map<String, dynamic> household) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HouseholdDetailsScreen(householdId: household['id'] as int),
      ),
    );
    if (mounted) await loadData();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Village Survey',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            onPressed: loadData,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addHousehold,
        icon: const Icon(Icons.add),
        label: const Text('Add Household'),
      ),
      body: SafeArea(
        child: isLoading
            ? const Center(child: CircularProgressIndicator())
            : SingleChildScrollView(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Welcome!',
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Manage your village household survey.',
                      style: TextStyle(color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: StatCard(
                            title: 'Households',
                            count: '$totalHouseholds',
                            icon: Icons.home_work_outlined,
                            color: const Color(0xFF176B55),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: StatCard(
                            title: 'Family Members',
                            count: '$totalMembers',
                            icon: Icons.people_outline,
                            color: const Color(0xFF2874B2),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 28),
                    const Text(
                      'Survey Management',
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ActionCard(
                      icon: Icons.person_add_alt_1,
                      title: 'Add New Household',
                      subtitle: 'Register a household and its members',
                      onTap: addHousehold,
                    ),
                    const SizedBox(height: 12),
                    ActionCard(
                      icon: Icons.groups_outlined,
                      title: 'View Households',
                      subtitle: 'Search, view, edit and delete records',
                      onTap: openHouseholdList,
                    ),
                    const SizedBox(height: 12),
                    ActionCard(
                      icon: Icons.file_download_outlined,
                      title: 'Export to Excel',
                      subtitle:
                          'Export all households or select specific households',
                      onTap: openExportScreen,
                    ),
                    const SizedBox(height: 24),
                    const Text(
                      'Recent Households',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (households.isEmpty)
                      const Card(
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Center(
                            child: Text('No households registered yet.'),
                          ),
                        ),
                      )
                    else
                      ...households.take(5).map((household) {
                        final members = household['members'] as List<dynamic>;

                        return Card(
                          child: ListTile(
                            leading: const CircleAvatar(
                              child: Icon(Icons.home_outlined),
                            ),
                            title: Text(
                              household['household_code']?.toString() ?? '',
                            ),
                            subtitle: Text(
                              'House: ${household['house_number']} • '
                              '${members.length} members',
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => openHouseholdDetails(household),
                          ),
                        );
                      }),
                  ],
                ),
              ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Household registration and editing
// -----------------------------------------------------------------------------

class HouseholdFormScreen extends StatefulWidget {
  final Map<String, dynamic>? household;

  const HouseholdFormScreen({super.key, this.household});

  @override
  State<HouseholdFormScreen> createState() => _HouseholdFormScreenState();
}

class _HouseholdFormScreenState extends State<HouseholdFormScreen> {
  final formKey = GlobalKey<FormState>();
  final houseNumberController = TextEditingController();

  final List<MemberDraft> members = [];
  bool isSaving = false;

  bool get isEditing => widget.household != null;

  String get householdCode {
    if (isEditing) {
      return widget.household!['household_code'].toString();
    }
    return 'Generated automatically';
  }

  @override
  void initState() {
    super.initState();

    if (isEditing) {
      houseNumberController.text = widget.household!['house_number'].toString();

      final savedMembers = widget.household!['members'] as List<dynamic>;

      for (final savedMember in savedMembers) {
        members.add(
          MemberDraft.fromMap(Map<String, dynamic>.from(savedMember as Map)),
        );
      }
    } else {
      members.add(MemberDraft());
    }
  }

  @override
  void dispose() {
    houseNumberController.dispose();
    for (final member in members) {
      member.dispose();
    }
    super.dispose();
  }

  void addMember() {
    setState(() {
      members.add(MemberDraft());
    });
  }

  void removeMember(int index) {
    if (members.length == 1) return;

    setState(() {
      members.removeAt(index).dispose();
    });
  }

  Future<void> saveHousehold() async {
    if (isSaving || !formKey.currentState!.validate()) return;

    final headCount = members.where((m) => m.isHead).length;

    if (headCount != 1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please mark exactly one family head.')),
      );
      return;
    }

    setState(() => isSaving = true);

    try {
      final memberData = members.map((member) {
        return <String, dynamic>{
          'name': member.name.text.trim(),
          'age': int.parse(member.age.text.trim()),
          'gender': member.gender,
          'profession': member.profession.text.trim(),
          'mobile': member.mobile.text.trim(),
          'is_head': member.isHead,
        };
      }).toList();

      final id = await DatabaseHelper.instance.saveHousehold(
        id: widget.household?['id'] as int?,
        houseNumber: houseNumberController.text.trim(),
        members: memberData,
      );

      final code = 'HH-${id.toString().padLeft(3, '0')}';

      if (!mounted) return;
      Navigator.pop(context, code);
    } catch (e) {
      if (!mounted) return;

      setState(() => isSaving = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to save household: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Household' : 'Add Household'),
      ),
      body: Form(
        key: formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Household Details',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      initialValue: householdCode,
                      readOnly: true,
                      decoration: const InputDecoration(
                        labelText: 'Automatic Household ID',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.tag),
                      ),
                    ),
                    const SizedBox(height: 14),
                    TextFormField(
                      controller: houseNumberController,
                      decoration: const InputDecoration(
                        labelText: 'House Number / Address',
                        hintText: 'Example: 12/A',
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.home_outlined),
                      ),
                      validator: (value) =>
                          value == null || value.trim().isEmpty
                          ? 'Enter house number or address'
                          : null,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Family Members',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: addMember,
                  icon: const Icon(Icons.add),
                  label: const Text('Add Member'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...List.generate(members.length, (index) {
              return MemberFormCard(
                key: ObjectKey(members[index]),
                index: index,
                member: members[index],
                onRemove: () => removeMember(index),
              );
            }),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: FilledButton.icon(
                onPressed: isSaving ? null : saveHousehold,
                icon: isSaving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.save_outlined),
                label: Text(isSaving ? 'Saving...' : 'Save Household'),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Member form
// -----------------------------------------------------------------------------

class MemberDraft {
  final name = TextEditingController();
  final age = TextEditingController();
  final profession = TextEditingController();
  final mobile = TextEditingController();

  String gender = 'Male';
  bool isHead = false;

  MemberDraft();

  MemberDraft.fromMap(Map<String, dynamic> data) {
    name.text = data['name']?.toString() ?? '';
    age.text = data['age']?.toString() ?? '';
    profession.text = data['profession']?.toString() ?? '';
    mobile.text = data['mobile']?.toString() ?? '';
    gender = data['gender']?.toString() ?? 'Male';
    isHead = data['is_head'] == 1 || data['is_head'] == true;
  }

  void dispose() {
    name.dispose();
    age.dispose();
    profession.dispose();
    mobile.dispose();
  }
}

class MemberFormCard extends StatefulWidget {
  final int index;
  final MemberDraft member;
  final VoidCallback onRemove;

  const MemberFormCard({
    super.key,
    required this.index,
    required this.member,
    required this.onRemove,
  });

  @override
  State<MemberFormCard> createState() => _MemberFormCardState();
}

class _MemberFormCardState extends State<MemberFormCard> {
  @override
  Widget build(BuildContext context) {
    final member = widget.member;

    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Member ${widget.index + 1}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                if (widget.index > 0)
                  IconButton(
                    onPressed: widget.onRemove,
                    icon: const Icon(Icons.delete_outline, color: Colors.red),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: member.name,
              decoration: const InputDecoration(
                labelText: 'Full Name *',
                border: OutlineInputBorder(),
              ),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Enter member name'
                  : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: member.age,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Age *',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final age = int.tryParse(value ?? '');
                if (age == null || age < 0 || age > 120) {
                  return 'Enter a valid age (0–120)';
                }
                return null;
              },
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: member.gender,
              decoration: const InputDecoration(
                labelText: 'Gender',
                border: OutlineInputBorder(),
              ),
              items: ['Male', 'Female', 'Other'].map((gender) {
                return DropdownMenuItem(value: gender, child: Text(gender));
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => member.gender = value);
                }
              },
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: member.profession,
              decoration: const InputDecoration(
                labelText: 'Profession',
                hintText: 'Example: Farmer, Student, Teacher',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: member.mobile,
              keyboardType: TextInputType.phone,
              maxLength: 10,
              decoration: const InputDecoration(
                labelText: 'Mobile Number (optional)',
                border: OutlineInputBorder(),
                counterText: '',
              ),
              validator: (value) {
                if (value != null &&
                    value.isNotEmpty &&
                    !RegExp(r'^[0-9]{10}$').hasMatch(value)) {
                  return 'Enter a valid 10-digit number';
                }
                return null;
              },
            ),
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Head of Family'),
              value: member.isHead,
              onChanged: (value) {
                setState(() => member.isHead = value ?? false);
              },
            ),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Household list, search, edit and delete
// -----------------------------------------------------------------------------

class HouseholdListScreen extends StatefulWidget {
  const HouseholdListScreen({super.key});

  @override
  State<HouseholdListScreen> createState() => _HouseholdListScreenState();
}

class _HouseholdListScreenState extends State<HouseholdListScreen> {
  List<Map<String, dynamic>> households = [];
  bool isLoading = true;
  String searchText = '';

  @override
  void initState() {
    super.initState();
    loadHouseholds();
  }

  Future<void> loadHouseholds({String? search}) async {
    if (search != null) {
      searchText = search;
    }

    setState(() => isLoading = true);

    try {
      final result = await DatabaseHelper.instance.getHouseholds(
        search: searchText,
      );

      if (!mounted) return;

      setState(() {
        households = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() => isLoading = false);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to load households: $e')));
    }
  }

  Future<void> openHouseholdDetails(Map<String, dynamic> household) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            HouseholdDetailsScreen(householdId: household['id'] as int),
      ),
    );
    if (mounted) await loadHouseholds();
  }

  Future<void> editHousehold(Map<String, dynamic> household) async {
    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => HouseholdFormScreen(household: household),
      ),
    );

    if (!mounted) return;

    await loadHouseholds();

    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Household $result updated successfully.')),
      );
    }
  }

  Future<void> deleteHousehold(Map<String, dynamic> household) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Household?'),
        content: Text(
          'Delete ${household['household_code']} and all its family members?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    try {
      await DatabaseHelper.instance.deleteHousehold(household['id'] as int);

      await loadHouseholds();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Household deleted successfully.')),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to delete household: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Households')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Search ID, house number or member name',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: searchText.isEmpty
                    ? null
                    : IconButton(
                        onPressed: () => loadHouseholds(search: ''),
                        icon: const Icon(Icons.clear),
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) {
                loadHouseholds(search: value);
              },
            ),
          ),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : households.isEmpty
                ? Center(
                    child: Text(
                      searchText.isEmpty
                          ? 'No households registered yet.'
                          : 'No matching households found.',
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(12),
                    itemCount: households.length,
                    itemBuilder: (context, index) {
                      final household = households[index];
                      final members = household['members'] as List<dynamic>;

                      final head = members.firstWhere(
                        (member) => member['is_head'] == 1,
                      );

                      return Card(
                        child: ListTile(
                          leading: const CircleAvatar(child: Icon(Icons.home)),
                          title: Text(
                            household['household_code'].toString(),
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'House: ${household['house_number']}\n'
                            'Family Head: ${head['name']}\n'
                            'Members: ${members.length}',
                          ),
                          isThreeLine: true,
                          onTap: () => openHouseholdDetails(household),
                          trailing: PopupMenuButton<String>(
                            onSelected: (value) {
                              if (value == 'edit') {
                                editHousehold(household);
                              } else if (value == 'delete') {
                                deleteHousehold(household);
                              }
                            },
                            itemBuilder: (context) => const [
                              PopupMenuItem(value: 'edit', child: Text('Edit')),
                              PopupMenuItem(
                                value: 'delete',
                                child: Text('Delete'),
                              ),
                            ],
                          ),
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

// -----------------------------------------------------------------------------
// Reusable dashboard widgets
// -----------------------------------------------------------------------------

class StatCard extends StatelessWidget {
  final String title;
  final String count;
  final IconData icon;
  final Color color;

  const StatCard({
    super.key,
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 15),
          Text(
            count,
            style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }
}

class ActionCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const ActionCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.white,
      elevation: 0,
      margin: EdgeInsets.zero,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE8F2EE),
          child: Icon(icon, color: const Color(0xFF176B55)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Household details
// -----------------------------------------------------------------------------

class HouseholdDetailsScreen extends StatefulWidget {
  final int householdId;

  const HouseholdDetailsScreen({super.key, required this.householdId});

  @override
  State<HouseholdDetailsScreen> createState() => _HouseholdDetailsScreenState();
}

class _HouseholdDetailsScreenState extends State<HouseholdDetailsScreen> {
  Map<String, dynamic>? household;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadHousehold();
  }

  Future<void> loadHousehold() async {
    setState(() => isLoading = true);
    try {
      final all = await DatabaseHelper.instance.getHouseholds();
      final matches = all.where((item) => item['id'] == widget.householdId);
      if (!mounted) return;
      setState(() {
        household = matches.isEmpty ? null : matches.first;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to load household: $e')));
    }
  }

  Future<void> editHousehold() async {
    final current = household;
    if (current == null) return;

    final result = await Navigator.push<String>(
      context,
      MaterialPageRoute(
        builder: (_) => HouseholdFormScreen(household: current),
      ),
    );

    if (!mounted) return;
    await loadHousehold();
    if (result != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Household $result updated successfully.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = household;
    final members = current?['members'] as List<dynamic>? ?? [];
    final head = members.where(
      (m) => m['is_head'] == 1 || m['is_head'] == true,
    );
    final headName = head.isEmpty ? 'Not set' : head.first['name'].toString();

    return Scaffold(
      appBar: AppBar(
        title: Text(
          current?['household_code']?.toString() ?? 'Household Details',
        ),
        actions: [
          IconButton(
            onPressed: isLoading || current == null ? null : loadHousehold,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
        ],
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : current == null
          ? const Center(
              child: Text('Household not found. It may have been deleted.'),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          current['household_code']?.toString() ?? '',
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 14),
                        _DetailRow(
                          label: 'House Number / Address',
                          value: current['house_number']?.toString() ?? '',
                        ),
                        _DetailRow(label: 'Family Head', value: headName),
                        _DetailRow(
                          label: 'Total Members',
                          value: '${members.length}',
                        ),
                        _DetailRow(
                          label: 'Registered On',
                          value: current['created_at']?.toString() ?? '',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Family Members (${members.length})',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                ...members.asMap().entries.map((entry) {
                  final index = entry.key;
                  final member = entry.value as Map;
                  final isHead =
                      member['is_head'] == 1 || member['is_head'] == true;
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${index + 1}. ${member['name'] ?? ''}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                  ),
                                ),
                              ),
                              if (isHead)
                                const Chip(
                                  label: Text('Family Head'),
                                  visualDensity: VisualDensity.compact,
                                ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          _DetailRow(
                            label: 'Age',
                            value: '${member['age'] ?? ''}',
                          ),
                          _DetailRow(
                            label: 'Gender',
                            value: '${member['gender'] ?? ''}',
                          ),
                          _DetailRow(
                            label: 'Profession',
                            value:
                                (member['profession'] ?? '').toString().isEmpty
                                ? 'Not provided'
                                : member['profession'].toString(),
                          ),
                          _DetailRow(
                            label: 'Mobile',
                            value: (member['mobile'] ?? '').toString().isEmpty
                                ? 'Not provided'
                                : member['mobile'].toString(),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 16),
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: editHousehold,
                    icon: const Icon(Icons.edit_outlined),
                    label: const Text('Edit Household'),
                  ),
                ),
              ],
            ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final String label;
  final String value;

  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 145,
            child: Text(label, style: TextStyle(color: Colors.grey.shade700)),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Excel export screen
// -----------------------------------------------------------------------------

class ExportScreen extends StatefulWidget {
  const ExportScreen({super.key});

  @override
  State<ExportScreen> createState() => _ExportScreenState();
}

class _ExportScreenState extends State<ExportScreen> {
  List<Map<String, dynamic>> households = [];
  final Set<int> selectedIds = {};
  bool isLoading = true;
  bool isExporting = false;

  @override
  void initState() {
    super.initState();
    loadHouseholds();
  }

  Future<void> loadHouseholds() async {
    try {
      final result = await DatabaseHelper.instance.getHouseholds();
      if (!mounted) return;
      setState(() {
        households = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Unable to load households: $e')));
    }
  }

  Future<void> exportData({required bool all}) async {
    if (isExporting) return;
    final chosen = all
        ? households
        : households
              .where((h) => selectedIds.contains(h['id'] as int))
              .toList();

    if (chosen.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            all
                ? 'No household records to export.'
                : 'Select at least one household.',
          ),
        ),
      );
      return;
    }

    setState(() => isExporting = true);
    try {
      await ExcelExportService.exportAndShare(chosen);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Excel file prepared for ${chosen.length} household(s).',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => isExporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final allSelected =
        households.isNotEmpty && selectedIds.length == households.length;

    return Scaffold(
      appBar: AppBar(title: const Text('Export to Excel')),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : households.isEmpty
          ? const Center(
              child: Text('No household records available to export.'),
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Export all households',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Create one Excel workbook containing all ${households.length} households and their family members.',
                            style: TextStyle(color: Colors.grey.shade700),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: isExporting
                                  ? null
                                  : () => exportData(all: true),
                              icon: const Icon(Icons.file_download_outlined),
                              label: const Text('Export All'),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Select households (${selectedIds.length} selected)',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            if (allSelected) {
                              selectedIds.clear();
                            } else {
                              selectedIds
                                ..clear()
                                ..addAll(households.map((h) => h['id'] as int));
                            }
                          });
                        },
                        child: Text(allSelected ? 'Clear all' : 'Select all'),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: ListView.builder(
                    itemCount: households.length,
                    itemBuilder: (context, index) {
                      final h = households[index];
                      final id = h['id'] as int;
                      final members = h['members'] as List<dynamic>;
                      final isSelected = selectedIds.contains(id);
                      return CheckboxListTile(
                        value: isSelected,
                        onChanged: (value) {
                          setState(() {
                            if (value == true) {
                              selectedIds.add(id);
                            } else {
                              selectedIds.remove(id);
                            }
                          });
                        },
                        title: Text(
                          h['household_code']?.toString() ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(
                          'House: ${h['house_number']} • ${members.length} members',
                        ),
                        secondary: const Icon(Icons.home_outlined),
                      );
                    },
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: FilledButton.icon(
                        onPressed: isExporting
                            ? null
                            : () => exportData(all: false),
                        icon: isExporting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : const Icon(Icons.download),
                        label: Text(
                          isExporting
                              ? 'Preparing Excel...'
                              : 'Export Selected (${selectedIds.length})',
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }
}
