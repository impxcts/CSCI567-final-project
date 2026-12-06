import 'package:flutter_test/flutter_test.dart';
import 'package:studyspot/ui/my_classes/view_models/my_classes_view_model.dart';

import '../../fakes/fakes.dart';

void main() {
  late FakeUserProfileRepository profile;
  late MyClassesViewModel vm;

  setUp(() {
    profile = FakeUserProfileRepository();
    vm = MyClassesViewModel(profile: profile);
  });

  test('shows the classes once they load', () async {
    expect(vm.loading, isTrue);
    profile.classes.add(['CSCI 567']);
    await settle();
    expect(vm.loading, isFalse);
    expect(vm.classes, ['CSCI 567']);
  });

  test('adds and removes classes', () async {
    await vm.add.execute(' csci 567 ');
    await vm.remove.execute('MATH 217');
    expect(profile.added, ['CSCI 567']);
    expect(profile.removed, ['MATH 217']);
  });
}
