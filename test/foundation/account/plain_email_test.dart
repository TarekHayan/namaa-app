import 'package:flutter_test/flutter_test.dart';
import 'package:namaa/foundation/account/plain_email.dart';

void main() {
  test('capitals and spaces around do not matter', () {
    expect(plainEmail('  Ali@People.Test '), 'ali@people.test');
  });

  test('the dots of Gmail do not matter', () {
    expect(plainEmail('ahmed.ali@gmail.com'), 'ahmedali@gmail.com');
    expect(plainEmail(' Ah.med..Ali@GMail.com '), 'ahmedali@gmail.com');
  });

  test('at another domain they do', () {
    expect(plainEmail('ahmed.ali@people.test'), 'ahmed.ali@people.test');
    expect(plainEmail('a.b@gmail.co'), 'a.b@gmail.co');
    expect(plainEmail('a.b@mygmail.com'), 'a.b@mygmail.com');
  });

  test('what follows a plus stays', () {
    expect(plainEmail('a.li+work.x@gmail.com'), 'ali+workx@gmail.com');
  });
}
