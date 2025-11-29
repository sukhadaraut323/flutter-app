import 'package:flutter/material.dart';
import '../services/request_service.dart';
import '../services/auth_service.dart';
import '../models/donation_request.dart';

class CreateRequestScreen extends StatefulWidget {
  const CreateRequestScreen({super.key});

  @override
  State<CreateRequestScreen> createState() => _CreateRequestScreenState();
}

class _CreateRequestScreenState extends State<CreateRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _hospitalController = TextEditingController();
  final _addressController = TextEditingController();
  final _descriptionController = TextEditingController();
  String? _bloodType;
  String? _organ;
  String _urgency = 'Medium';
  bool _submitting = false;

  final _requestService = RequestService();
  final _authService = AuthService();

  final List<String> _bloodTypes = ['A+','A-','B+','B-','AB+','AB-','O+','O-'];
  final List<String> _organs = ['Heart','Kidney','Liver','Lungs','Pancreas','Intestines','Corneas'];

  @override
  void dispose() {
    _hospitalController.dispose();
    _addressController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() { _submitting = true; });
    try {
      final user = await _authService.getCurrentUser();
      if (user == null) throw Exception('Not logged in');

      final request = DonationRequest(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        requesterId: user.id,
        bloodType: _bloodType,
        organ: _organ,
        urgencyLevel: _urgency,
        hospitalName: _hospitalController.text.trim(),
        hospitalAddress: _addressController.text.trim(),
        requestDate: DateTime.now(),
        status: 'open',
        description: _descriptionController.text.trim().isEmpty ? null : _descriptionController.text.trim(),
        latitude: null,
        longitude: null,
      );

      await _requestService.createRequest(request);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Request created')));
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
      );
    } finally {
      if (mounted) setState(() { _submitting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Request')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      DropdownButtonFormField<String>(
                        value: _bloodType,
                        items: _bloodTypes.map((b)=>DropdownMenuItem(value:b, child: Text(b))).toList(),
                        decoration: const InputDecoration(labelText: 'Blood Type'),
                        onChanged: (v)=> setState(()=> _bloodType = v),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _organ,
                        items: _organs.map((o)=>DropdownMenuItem(value:o, child: Text(o))).toList(),
                        decoration: const InputDecoration(labelText: 'Organ (optional)'),
                        onChanged: (v)=> setState(()=> _organ = v),
                      ),
                      const SizedBox(height: 12),
                      DropdownButtonFormField<String>(
                        value: _urgency,
                        items: const [
                          DropdownMenuItem(value:'Low', child: Text('Low')),
                          DropdownMenuItem(value:'Medium', child: Text('Medium')),
                          DropdownMenuItem(value:'High', child: Text('High')),
                        ],
                        decoration: const InputDecoration(labelText: 'Urgency'),
                        onChanged: (v)=> setState(()=> _urgency = v ?? 'Medium'),
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _hospitalController,
                        decoration: const InputDecoration(labelText: 'Hospital Name'),
                        validator: (v){ if (v==null || v.trim().isEmpty) return 'Required'; return null; },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _addressController,
                        decoration: const InputDecoration(labelText: 'Hospital Address'),
                        validator: (v){ if (v==null || v.trim().isEmpty) return 'Required'; return null; },
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: _descriptionController,
                        decoration: const InputDecoration(labelText: 'Description (optional)'),
                        maxLines: 3,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              _submitting
                  ? const Center(child: CircularProgressIndicator())
                  : ElevatedButton.icon(
                      onPressed: _submit,
                      icon: const Icon(Icons.check),
                      label: const Text('Submit Request'),
                    ),
            ],
          ),
        ),
      ),
    );
  }
}


