import 'package:mineral/src/api/common/commands/builder/translation.dart';
import 'package:mineral/src/api/common/lang.dart';
import 'package:mineral/src/infrastructure/io/exceptions/command_name_exception.dart';

final class CommandHelper {
  final _regex = RegExp(
    r"^[-_'\p{L}\p{N}\p{sc=Deva}\p{sc=Thai}]{1,32}$",
    unicode: true,
  );

  Map<String, String>? extractTranslations(
    String key,
    Translation translations,
  ) {
    if (translations.translations[key] case final Map<Lang, String> elements) {
      return elements.entries.fold({}, (acc, element) {
        return {...?acc, element.key.uid: element.value};
      });
    }

    return null;
  }

  bool isValidName(String name) => _regex.hasMatch(name.toLowerCase());

  void verifyName(String name) {
    if (!isValidName(name)) {
      throw CommandNameException('Invalid command name for $name.');
    }
  }
}
