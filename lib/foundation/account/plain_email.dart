/// One email, however it was typed. Gmail takes an address for the same mailbox
/// whatever its dots, so there they go, as the server drops them too.
String plainEmail(String email) {
  const gmail = '@gmail.com';
  final low = email.trim().toLowerCase();
  if (!low.endsWith(gmail)) return low;
  final name = low.substring(0, low.length - gmail.length);
  return '${name.replaceAll('.', '')}$gmail';
}
