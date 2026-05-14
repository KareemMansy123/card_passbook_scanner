import 'package:equatable/equatable.dart';

class BankDetails extends Equatable {
  const BankDetails({
    this.accountHolderName,
    this.accountNumber,
    this.ifscCode,
    this.bankName,
  });

  final String? accountHolderName;
  final String? accountNumber;
  final String? ifscCode;
  final String? bankName;

  bool get hasName =>
      accountHolderName != null && accountHolderName!.isNotEmpty;
  bool get hasAccount =>
      accountNumber != null && accountNumber!.isNotEmpty;
  bool get hasIfsc => ifscCode != null && ifscCode!.isNotEmpty;
  bool get isEmpty => !hasName && !hasAccount && !hasIfsc;

  String maskedAccount({int visible = 4, String maskChar = 'X'}) {
    if (!hasAccount) return '';
    final String acc = accountNumber!;
    if (acc.length <= visible) return acc;
    final String last = acc.substring(acc.length - visible);
    return '${maskChar * (acc.length - visible)}$last';
  }

  @override
  List<Object?> get props =>
      <Object?>[accountHolderName, accountNumber, ifscCode, bankName];
}
