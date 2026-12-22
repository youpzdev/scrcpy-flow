enum Language {
  en('English'),
  ru('Русский');

  const Language(this.title);

  final String title;

  static Language fromLocale(String locale) => locale.toLowerCase().startsWith('ru') ? ru : en;
}
