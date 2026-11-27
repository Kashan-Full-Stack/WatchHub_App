import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../models/user.dart';
import '../../service/auth_provider.dart';
import '../../../theme/app_theme.dart';
import '../../../widgets/custom_text_field.dart';
import '../../../widgets/empty_state.dart';
import '../../../widgets/primary_button.dart';

class AddressesScreen extends StatelessWidget {
  AddressesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final addresses = auth.currentUser?.addresses ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text('Shipping Addresses'),
        actions: [
          IconButton(
            onPressed: () => _showAddSheet(context),
            icon: Icon(Icons.add_circle_outline),
          ),
        ],
      ),
      body: addresses.isEmpty
          ? EmptyState(
              icon: Icons.location_on_outlined,
              title: 'No addresses saved',
              message: 'Add a shipping address to speed up checkout.',
            )
          : ListView.separated(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 20),
              itemCount: addresses.length,
              separatorBuilder: (_, __) => SizedBox(height: 12),
              itemBuilder: (context, index) {
                final address = addresses[index];
                return Container(
                  padding: EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.location_on, color: AppColors.gold),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(address.label, style: TextStyle(fontWeight: FontWeight.w700)),
                            Text(
                              '${address.line1}, ${address.city}, ${address.postalCode}, ${address.country}',
                              style: TextStyle(color: AppColors.slate, fontSize: 13),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
    );
  }

  void _showAddSheet(BuildContext context) {
    final labelController = TextEditingController();
    final lineController = TextEditingController();
    final cityController = TextEditingController();
    final postalController = TextEditingController();
    final countryController = TextEditingController(text: 'Pakistan');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(sheetContext).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add Address', style: Theme.of(context).textTheme.headlineSmall),
            SizedBox(height: 16),
            CustomTextField(label: 'Label (e.g. Home, Office)', controller: labelController),
            SizedBox(height: 12),
            CustomTextField(label: 'Street address', controller: lineController),
            SizedBox(height: 12),
            CustomTextField(label: 'City', controller: cityController),
            SizedBox(height: 12),
            CustomTextField(label: 'Postal code', controller: postalController),
            SizedBox(height: 12),
            CustomTextField(label: 'Country', controller: countryController),
            SizedBox(height: 20),
            PrimaryButton(
              label: 'Save address',
              onPressed: () {
                if (lineController.text.trim().isEmpty || cityController.text.trim().isEmpty) {
                  return;
                }
                context.read<AuthProvider>().addAddress(
                      ShippingAddress(
                        label: labelController.text.trim().isEmpty
                            ? 'Address'
                            : labelController.text.trim(),
                        line1: lineController.text.trim(),
                        city: cityController.text.trim(),
                        postalCode: postalController.text.trim(),
                        country: countryController.text.trim(),
                      ),
                    );
                Navigator.pop(sheetContext);
              },
            ),
          ],
        ),
      ),
    );
  }
}
