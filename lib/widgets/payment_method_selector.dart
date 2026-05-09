import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

class PaymentMethodSelector extends StatelessWidget {
  final String selectedMethod;
  final Function(String) onChanged;

  const PaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('payment_method'.tr(), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _buildPaymentOption(
              icon: Icons.qr_code_scanner,
              label: 'Bankily',
              value: 'bankily',
              color: Colors.blue,
            ),
            _buildPaymentOption(
              icon: Icons.account_balance_wallet,
              label: 'Masrivi',
              value: 'masrivi',
              color: Colors.purple,
            ),
            _buildPaymentOption(
              icon: Icons.credit_card,
              label: 'Sedad',
              value: 'sedad',
              color: Colors.green,
            ),
            _buildPaymentOption(
              icon: Icons.phone_android,
              label: 'Moov Money',
              value: 'moov',
              color: Colors.orange,
            ),
            _buildPaymentOption(
              icon: Icons.money,
              label: 'دفع نقدي',
              value: 'cash',
              color: Colors.grey,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildPaymentOption({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    final isSelected = selectedMethod == value;
    
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          border: Border.all(
            color: isSelected ? color : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(12),
          color: isSelected ? color.withOpacity(0.05) : Colors.white,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: isSelected ? color : Colors.grey, size: 20),
            const SizedBox(width: 8),
            Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.grey,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (isSelected)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Icon(Icons.check_circle, color: color, size: 16),
              ),
          ],
        ),
      ),
    );
  }
}
