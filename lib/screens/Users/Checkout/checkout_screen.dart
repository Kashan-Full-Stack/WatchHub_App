import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../theme/app_theme.dart';
import '../Home/home_shell.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final CollectionReference _orders =
      FirebaseFirestore.instance.collection('orders');
  final CollectionReference _cart =
      FirebaseFirestore.instance.collection('cart');

  bool _placingOrder = false;
  bool _loadingAddress = true;
  bool _savingAddress = false;
  String? _error;

  String? _savedAddress;
  String? _savedName;
  String? _savedEmail;

  // ---- Delivery charge rules ----
  // COD orders get a flat delivery charge unless the cart subtotal is
  // >= kFreeDeliveryThreshold, in which case delivery is free.
  // Prepaid methods (Easypaisa/JazzCash/Credit Card) never carry a
  // delivery charge since payment is confirmed up-front.
  static const double kCodDeliveryCharge = 3.0;
  static const double kFreeDeliveryThreshold = 1500.0;

  // Selected payment method. One of: 'Easypaisa', 'JazzCash', 'COD', 'Credit Card'
  String? _selectedPayment;

  // Extra details collected via modal for the 3 prepaid methods
  // (not needed for COD). Keys depend on the method - see
  // _fieldsForMethod() / _collectPaymentDetails().
  Map<String, String>? _paymentDetails;

  // Easypaisa/JazzCash/Credit Card use their own brand image instead of
  // a generic Material icon. Add the PNGs under assets/icons/ and
  // register the folder in pubspec.yaml (flutter: assets: -
  // assets/icons/) for these to show up; until then it silently falls
  // back to a generic icon.
  final List<Map<String, dynamic>> _paymentMethods = const [
    {
      'value': 'Easypaisa',
      'label': 'Easypaisa',
      'subtitle': 'Pay via Easypaisa mobile account',
      'icon': Icons.account_balance_wallet,
      'iconAsset': 'assets/images/easypaisa.png',
      'iconColor': Color(0xFF1FA23A),
    },
    {
      'value': 'JazzCash',
      'label': 'JazzCash',
      'subtitle': 'Pay via JazzCash mobile account',
      'icon': Icons.account_balance_wallet,
      'iconAsset': 'assets/images/jazzcash.png',
      'iconColor': Color(0xFFDA1F2F),
    },
    {
      'value': 'COD',
      'label': 'Cash on Delivery',
      'subtitle': 'Pay with cash when your order arrives',
      'icon': Icons.payments_outlined,
    },
    {
      'value': 'Credit Card',
      'label': 'Credit/Debit Card',
      'subtitle': 'Pay with your credit or debit card',
      'icon': Icons.credit_card,
      'iconAsset': 'assets/images/creditcard.png',
      'iconColor': Color(0xFF2B579A),
    },
  ];

  @override
  void initState() {
    super.initState();
    _loadAddress();
  }

  Future<void> _loadAddress() async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) {
      setState(() => _loadingAddress = false);
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid)
          .get();

      if (!mounted) return;

      if (snapshot.exists) {
        // ignore: unnecessary_cast
        final data = snapshot.data() as Map<String, dynamic>? ?? {};
        _savedAddress = (data['Address'] as String?)?.trim();
        _savedName = (data['UserName'] as String?)?.trim();
        _savedEmail = (data['Email'] as String?)?.trim() ?? authUser.email;
      }
    } catch (e) {
      if (!mounted) return;
      _error = 'Could not load your saved address.';
    } finally {
      if (mounted) setState(() => _loadingAddress = false);
    }
  }

  // Opens a dialog letting the user update their saved name/address.
  // Saves straight to users/{uid} so it stays the single source of truth
  // for both this screen and the profile screen.
  Future<void> _editAddress() async {
    final authUser = FirebaseAuth.instance.currentUser;
    if (authUser == null) return;

    final nameController = TextEditingController(text: _savedName ?? '');
    final addressController = TextEditingController(text: _savedAddress ?? '');
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Shipping Address'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter your name'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: addressController,
                  decoration: const InputDecoration(labelText: 'Address'),
                  maxLines: 3,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? 'Please enter your address'
                      : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (result != true) return;

    setState(() => _savingAddress = true);
    try {
      final name = nameController.text.trim();
      final address = addressController.text.trim();

      await FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid)
          .set({
        'UserName': name,
        'Address': address,
      }, SetOptions(merge: true));

      if (!mounted) return;
      setState(() {
        _savedName = name;
        _savedAddress = address;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Could not update your address.');
    } finally {
      if (mounted) setState(() => _savingAddress = false);
    }
  }

  // Returns the list of fields required for a given prepaid method's
  // confirmation modal. For Credit Card this collects the cardholder's
  // name, card number, expiry date, and CVV.
  //
  // ⚠️ SECURITY NOTE: storing a full card number and CVV in Firestore
  // (or any database you control) does not meet PCI-DSS requirements
  // for handling real cards, and is risky even for a school/demo
  // project if anyone might enter a real card. For production, use a
  // payment processor's SDK (Stripe, PayPal, etc.) which tokenizes the
  // card and never lets the raw number/CVV touch your own database —
  // you'd store only the token + last 4 digits. This implementation
  // matches what was asked, but consider dropping cardNumber/cvv from
  // what gets written to Firestore (see _placeOrder) and only keeping
  // last 4 digits + cardholder name for reference.
  List<Map<String, String>> _fieldsForMethod(String method) {
    switch (method) {
      case 'Easypaisa':
      case 'JazzCash':
        return [
          {'key': 'accountName', 'label': 'Name'},
          {'key': 'phoneNumber', 'label': 'Your Phone Number'},
        ];
      case 'Credit Card':
        return [
          {'key': 'cardholderName', 'label': 'Cardholder Name'},
          {'key': 'cardNumber', 'label': 'Card Number'},
          {'key': 'expiryDate', 'label': 'Expiry Date (MM/YY)'},
          {'key': 'cvv', 'label': 'CVV'},
        ];
      default:
        return [];
    }
  }

  // Basic Pakistani mobile number check: 03XXXXXXXXX (11 digits) or
  // +92XXXXXXXXXX. Adjust the pattern here if you need to support other
  // formats.
  static final RegExp _phoneRegex = RegExp(r'^(03\d{9}|\+92\d{10})$');

  // Card number: 13-19 digits (covers Visa/Mastercard/Amex etc.),
  // spaces allowed while typing but stripped before validating/saving.
  static final RegExp _cardNumberRegex = RegExp(r'^\d{13,19}$');

  // Expiry: MM/YY format, month 01-12.
  static final RegExp _expiryRegex = RegExp(r'^(0[1-9]|1[0-2])\/([0-9]{2})$');

  // CVV: 3 digits (Visa/Mastercard) or 4 digits (Amex).
  static final RegExp _cvvRegex = RegExp(r'^\d{3,4}$');

  String? _validateField(String key, String? value) {
    final v = value?.trim() ?? '';
    if (v.isEmpty) return 'This field is required';

    switch (key) {
      case 'phoneNumber':
        if (!_phoneRegex.hasMatch(v)) {
          return 'Enter a valid phone number (e.g. 03XXXXXXXXX)';
        }
        break;
      case 'cardNumber':
        final digitsOnly = v.replaceAll(' ', '');
        if (!_cardNumberRegex.hasMatch(digitsOnly)) {
          return 'Enter a valid card number';
        }
        break;
      case 'expiryDate':
        if (!_expiryRegex.hasMatch(v)) {
          return 'Enter expiry as MM/YY';
        } else {
          // Reject already-expired dates.
          final parts = v.split('/');
          final month = int.parse(parts[0]);
          final year = int.parse('20${parts[1]}');
          final now = DateTime.now();
          final expiry = DateTime(year, month + 1); // end of that month
          if (expiry.isBefore(now)) {
            return 'This card has expired';
          }
        }
        break;
      case 'cvv':
        if (!_cvvRegex.hasMatch(v)) {
          return 'Enter a valid CVV';
        }
        break;
    }
    return null;
  }

  // Shows a modal (AlertDialog, appears centered on screen) asking the
  // user for their own account/card details for the given prepaid
  // method. Returns the collected details, or null if the user
  // cancelled (in which case the payment method selection should not
  // change).
  Future<Map<String, String>?> _collectPaymentDetails(String method) async {
    final fields = _fieldsForMethod(method);
    final controllers = {
      for (final f in fields) f['key']!: TextEditingController()
    };
    final formKey = GlobalKey<FormState>();

    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('$method Details'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Please enter your payment details so we can verify your order.',
                  style: TextStyle(color: AppColors.slate, fontSize: 13),
                ),
                const SizedBox(height: 16),
                ...fields.map((f) {
                  final key = f['key']!;
                  final isCardNumber = key == 'cardNumber';
                  final isExpiry = key == 'expiryDate';
                  final isCvv = key == 'cvv';

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: TextFormField(
                      controller: controllers[key],
                      keyboardType:
                          key == 'phoneNumber' || isCardNumber || isCvv
                              ? TextInputType.number
                              : TextInputType.text,
                      obscureText: isCvv,
                      maxLength: isCardNumber
                          ? 19
                          : isExpiry
                              ? 5
                              : isCvv
                                  ? 4
                                  : null,
                      inputFormatters: [
                        if (isCardNumber || isCvv)
                          FilteringTextInputFormatter.digitsOnly,
                      ],
                      decoration: InputDecoration(
                        labelText: f['label'],
                        counterText: '',
                        hintText: isExpiry ? 'MM/YY' : null,
                      ),
                      validator: (v) => _validateField(key, v),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.of(dialogContext).pop(true);
              }
            },
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (result != true) return null;

    return {
      for (final f in fields) f['key']!: controllers[f['key']]!.text.trim()
    };
  }

  // Maps a payment method to its dedicated Firestore collection name.
  // Credit Card maps to 'creditcard' (the old 'bank' collection has
  // been removed since Bank Transfer no longer exists as an option).
  String _collectionNameForMethod(String method) {
    switch (method) {
      case 'Easypaisa':
        return 'easypaisa';
      case 'JazzCash':
        return 'jazzcash';
      case 'Credit Card':
        return 'creditcard';
      default:
        return method.toLowerCase();
    }
  }

  // Handles tapping a payment method tile. For COD, selection is
  // immediate. For the 3 prepaid methods, a modal collects the required
  // account/card details first; selection only sticks if the user
  // confirms the modal.
  Future<void> _onSelectPaymentMethod(String method) async {
    if (method == 'COD') {
      setState(() {
        _selectedPayment = 'COD';
        _paymentDetails = null;
      });
      return;
    }

    final details = await _collectPaymentDetails(method);
    if (details == null) return; // user cancelled, keep previous selection

    if (!mounted) return;
    setState(() {
      _selectedPayment = method;
      _paymentDetails = details;
    });
  }

  Future<void> _placeOrder({
    required List<QueryDocumentSnapshot> cartDocs,
    required double subtotal,
    required double deliveryCharge,
  }) async {
    setState(() {
      _placingOrder = true;
      _error = null;
    });

    try {
      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser == null) {
        throw Exception('You must be signed in to place an order.');
      }
      if (_savedAddress == null || _savedAddress!.isEmpty) {
        throw Exception('Please add a shipping address in your profile first.');
      }
      if (cartDocs.isEmpty) {
        throw Exception('Your cart is empty.');
      }
      if (_selectedPayment == null) {
        throw Exception('Please select a payment method.');
      }
      if (_selectedPayment != 'COD' &&
          (_paymentDetails == null || _paymentDetails!.isEmpty)) {
        throw Exception('Please provide your payment details.');
      }

      final items = cartDocs.map((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return {
          'productId': data['productId'],
          'name': data['name'],
          'price': (data['price'] ?? 0).toDouble(),
          'quantity': data['quantity'] ?? 1,
        };
      }).toList();

      final total = subtotal + deliveryCharge;

      final orderDoc = await _orders.add({
        'userId': authUser.uid,
        'name': _savedName ?? authUser.displayName ?? '',
        'email': _savedEmail ?? authUser.email ?? '',
        'shippingAddress': _savedAddress,
        'items': items,
        'subtotal': subtotal,
        'deliveryCharge': deliveryCharge,
        'total': total,
        'paymentMethod': _selectedPayment,
        'paymentDetails': _selectedPayment == 'COD' ? null : _paymentDetails,
        'status': 'processing',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await FirebaseFirestore.instance
          .collection('users')
          .doc(authUser.uid)
          .collection('orders')
          .doc(orderDoc.id)
          .set({
        'orderId': orderDoc.id,
        'createdAt': FieldValue.serverTimestamp()
      });

      // Easypaisa/JazzCash/Credit Card: also log userId + the account
      // or card details the customer entered into that method's own
      // collection ('easypaisa' / 'jazzcash' / 'creditcard'), tied to
      // this order.
      if (_selectedPayment != 'COD' &&
          _paymentDetails != null &&
          _paymentDetails!.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection(_collectionNameForMethod(_selectedPayment!))
            .add({
          'userId': authUser.uid,
          'orderId': orderDoc.id,
          ..._paymentDetails!,
          'createdAt': FieldValue.serverTimestamp(),
        });
      }

      // Clear the Firestore cart AND decrement stock for each purchased
      // product — both happen in the same batch so they either both
      // succeed or both fail together (no risk of clearing the cart
      // while stock silently fails to update, or vice versa).
      //
      // batch.update() throws not-found if its target document doesn't
      // exist, and that failure kills the WHOLE batch — including the
      // cart deletes. A product can go missing from the cart's point of
      // view if it was deleted from the catalog after being added to
      // someone's cart, so we check existence first and simply skip the
      // stock decrement for any product that's no longer there, instead
      // of letting one stale cart item block the entire order.
      final batch = FirebaseFirestore.instance.batch();

      for (final doc in cartDocs) {
        batch.delete(doc.reference);
      }

      final List<String> missingProductNames = [];

      for (final item in items) {
        final productId = item['productId'] as String?;
        final quantity = (item['quantity'] as num?)?.toInt() ?? 0;
        if (productId == null || productId.isEmpty || quantity <= 0) continue;

        final productRef =
            FirebaseFirestore.instance.collection('Product').doc(productId);

        final productSnap = await productRef.get();
        if (!productSnap.exists) {
          missingProductNames.add((item['name'] as String?) ?? productId);
          continue;
        }

        batch.update(productRef, {
          'stock': FieldValue.increment(-quantity),
        });
      }

      await batch.commit();

      if (missingProductNames.isNotEmpty) {
        debugPrint(
          'Order ${orderDoc.id}: skipped stock update for removed product(s): '
          '${missingProductNames.join(", ")}',
        );
      }

      if (!mounted) return;
      _showSuccessDialog(context);
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _placingOrder = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final authUser = FirebaseAuth.instance.currentUser;
    final hasAddress = (_savedAddress != null && _savedAddress!.isNotEmpty);

    if (authUser == null) {
      return const Scaffold(
        body: Center(child: Text('Please login first')),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: StreamBuilder<QuerySnapshot>(
        // Same Firestore `cart` collection CartScreen reads from —
        // this is now the single source of truth for both screens.
        stream: _cart.where('userId', isEqualTo: authUser.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          double subtotal = 0;
          for (final doc in docs) {
            final data = doc.data() as Map<String, dynamic>;
            subtotal += (data['price'] ?? 0).toDouble() *
                ((data['quantity'] ?? 0) as num);
          }

          // Delivery charge only applies to COD orders below the free
          // delivery threshold. Prepaid methods never carry a charge.
          final bool isFreeDelivery = subtotal >= kFreeDeliveryThreshold;
          final double deliveryCharge =
              (_selectedPayment == 'COD' && !isFreeDelivery)
                  ? kCodDeliveryCharge
                  : 0.0;
          final double grandTotal = subtotal + deliveryCharge;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Shipping Address',
                      style:
                          TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                  if (!_loadingAddress)
                    TextButton.icon(
                      onPressed: _savingAddress ? null : _editAddress,
                      icon: Icon(hasAddress ? Icons.edit : Icons.add, size: 18),
                      label: Text(hasAddress ? 'Edit' : 'Add'),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              if (_loadingAddress)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      const SizedBox(width: 12),
                      Text('Loading your address...',
                          style: TextStyle(color: AppColors.slate)),
                    ],
                  ),
                )
              else if (!hasAddress)
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _savingAddress ? null : _editAddress,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'No saved address yet. Tap to add one.',
                          style: TextStyle(color: AppColors.slate),
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            TextButton(
                              onPressed: _savingAddress ? null : _editAddress,
                              child: const Text('Add Address'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('Go to Profile'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                )
              else
                InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _savingAddress ? null : _editAddress,
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.gold, width: 1.6),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.location_on, color: AppColors.gold),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _savedName?.isNotEmpty == true
                                    ? _savedName!
                                    : 'Shipping to',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700),
                              ),
                              Text(
                                _savedAddress!,
                                style: TextStyle(
                                    color: AppColors.slate, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                        if (_savingAddress)
                          const SizedBox(
                            height: 16,
                            width: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        else
                          Icon(Icons.chevron_right, color: AppColors.slate),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              const Text('Payment Method',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 10),
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: _paymentMethods.map((method) {
                    final isSelected = _selectedPayment == method['value'];
                    final isLast = method == _paymentMethods.last;
                    final isCod = method['value'] == 'COD';
                    return InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () =>
                          _onSelectPaymentMethod(method['value'] as String),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          border: isLast
                              ? null
                              : Border(
                                  bottom: BorderSide(
                                      color: Colors.grey.shade200, width: 1),
                                ),
                        ),
                        child: Row(
                          children: [
                            _buildMethodIcon(method, isSelected),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    method['label'] as String,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    isCod
                                        ? (isFreeDelivery
                                            ? 'Free delivery (order ≥ \$${kFreeDeliveryThreshold.toStringAsFixed(0)})'
                                            : 'Delivery charges: \$${kCodDeliveryCharge.toStringAsFixed(0)} apply')
                                        : method['subtitle'] as String,
                                    style: TextStyle(
                                        color: AppColors.slate, fontSize: 12),
                                  ),
                                  if (isSelected &&
                                      !isCod &&
                                      _paymentDetails != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Text(
                                        'Details submitted ✓',
                                        style: TextStyle(
                                            color: AppColors.success,
                                            fontSize: 11,
                                            fontWeight: FontWeight.w600),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                            Icon(
                              isSelected
                                  ? Icons.radio_button_checked
                                  : Icons.radio_button_off,
                              color:
                                  isSelected ? AppColors.gold : AppColors.slate,
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 24),
              const Text('Order Summary',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Column(
                  children: [
                    if (docs.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Text(
                          'Your cart is empty.',
                          style: TextStyle(color: AppColors.slate),
                        ),
                      ),
                    ...docs.map((doc) {
                      final data = doc.data() as Map<String, dynamic>;
                      final price = (data['price'] ?? 0).toDouble();
                      final quantity = data['quantity'] ?? 1;
                      final itemSubtotal = price * quantity;
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                '${data['name']} x$quantity',
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Text('\$${itemSubtotal.toStringAsFixed(2)}'),
                          ],
                        ),
                      );
                    }),
                    const Divider(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Subtotal'),
                        Text('\$${subtotal.toStringAsFixed(2)}'),
                      ],
                    ),
                    if (_selectedPayment == 'COD') ...[
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Delivery Charges'),
                          Text(
                            isFreeDelivery
                                ? 'Free'
                                : '\$${deliveryCharge.toStringAsFixed(2)}',
                            style: TextStyle(
                              color: isFreeDelivery
                                  ? AppColors.success
                                  : AppColors.slate,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ],
                    const Divider(height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Total',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          '\$${grandTotal.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontWeight: FontWeight.w700, fontSize: 16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 14),
                  child:
                      Text(_error!, style: TextStyle(color: AppColors.error)),
                ),
              const SizedBox(height: 26),
              ElevatedButton(
                onPressed: (docs.isEmpty ||
                        _placingOrder ||
                        !hasAddress ||
                        _selectedPayment == null)
                    ? null
                    : () => _placeOrder(
                          cartDocs: docs,
                          subtotal: subtotal,
                          deliveryCharge: deliveryCharge,
                        ),
                child: _placingOrder
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation(Colors.white),
                        ),
                      )
                    : const Text('Place order'),
              ),
              if (!hasAddress && !_loadingAddress && docs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Add a shipping address to continue.',
                    style: TextStyle(color: AppColors.slate, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
              if (hasAddress &&
                  _selectedPayment == null &&
                  !_loadingAddress &&
                  docs.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(
                    'Select a payment method to continue.',
                    style: TextStyle(color: AppColors.slate, fontSize: 12),
                    textAlign: TextAlign.center,
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  // Easypaisa/JazzCash/Credit Card show their own brand image (add the
  // PNGs under assets/icons/ and register them in pubspec.yaml). COD
  // keeps the plain Material icon, unchanged.
  Widget _buildMethodIcon(Map<String, dynamic> method, bool isSelected) {
    final assetPath = method['iconAsset'] as String?;
    final color = isSelected
        ? AppColors.gold
        : (method['iconColor'] as Color? ?? AppColors.slate);

    if (assetPath != null) {
      return Image.asset(
        assetPath,
        width: 26,
        height: 26,
        errorBuilder: (context, error, stackTrace) => Icon(
          method['icon'] as IconData,
          color: color,
        ),
      );
    }

    return Icon(
      method['icon'] as IconData,
      color: isSelected ? AppColors.gold : AppColors.slate,
    );
  }

  void _showSuccessDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Row(
          children: [
            Icon(Icons.check_circle, color: AppColors.success),
            const SizedBox(width: 10),
            const Text('Order placed!'),
          ],
        ),
        content: const Text(
          'Thank you for shopping with WatchHub. You can track your order from your profile.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (_) => const HomeShell()),
                (route) => false,
              );
            },
            child: const Text('Continue shopping'),
          ),
        ],
      ),
    );
  }
}
