/// OpenAI 설정을 한곳에서 관리하는 파일
///
/// API 키는 코드에 직접 적지 말고 실행할 때 넣어 주세요.
///   flutter run --dart-define=OPENAI_API_KEY=sk-proj-...
/// (Android Studio: Run > Edit Configurations > Additional run args 에 위 옵션 입력)
const String kOpenAiApiKey = '';

String get openAiKey => kOpenAiApiKey.replaceAll(RegExp(r'\s'), '');

const String kOpenAiEndpoint = 'https://api.openai.com/v1/chat/completions';
const String kOpenAiModel = 'gpt-4o-mini';
const double kOpenAiTemperature = 0.4;
const Duration kOpenAiTimeout = Duration(seconds: 60);

const String kMissingKeyMessage =
    'API 키가 없어요. 실행할 때 --dart-define=OPENAI_API_KEY=키 로 넣어 주세요!';
