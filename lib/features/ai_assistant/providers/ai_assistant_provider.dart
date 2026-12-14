import 'package:riverpod/riverpod.dart';

/// Supported AI providers.
enum AiProvider { openai, anthropic, gemini, ollama, custom }

/// State of the AI assistant.
class AiAssistantState {
  const AiAssistantState({
    this.provider = AiProvider.openai,
    this.apiKey,
    this.baseUrl,
    this.model = 'gpt-4o',
    this.isLoading = false,
    this.lastResponse,
    this.error,
  });

  final AiProvider provider;
  final String? apiKey;
  final String? baseUrl;
  final String model;
  final bool isLoading;
  final String? lastResponse;
  final String? error;

  AiAssistantState copyWith({
    AiProvider? provider,
    String? apiKey,
    String? baseUrl,
    String? model,
    bool? isLoading,
    String? lastResponse,
    String? error,
  }) {
    return AiAssistantState(
      provider: provider ?? this.provider,
      apiKey: apiKey ?? this.apiKey,
      baseUrl: baseUrl ?? this.baseUrl,
      model: model ?? this.model,
      isLoading: isLoading ?? this.isLoading,
      lastResponse: lastResponse ?? this.lastResponse,
      error: error ?? this.error,
    );
  }
}

/// Provider for AI assistant configuration and interactions.
final aiAssistantProvider = StateNotifierProvider<AiAssistantNotifier, AiAssistantState>((ref) {
  return AiAssistantNotifier();
});

class AiAssistantNotifier extends StateNotifier<AiAssistantState> {
  AiAssistantNotifier() : super(const AiAssistantState());

  void setProvider(AiProvider provider) {
    state = state.copyWith(provider: provider);
  }

  void setApiKey(String key) {
    state = state.copyWith(apiKey: key);
  }

  void setModel(String model) {
    state = state.copyWith(model: model);
  }

  Future<void> generateTestCase(String requirement) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      // Placeholder: real implementation would call LLM API.
      await Future<void>.delayed(const Duration(seconds: 1));
      state = state.copyWith(
        isLoading: false,
        lastResponse:
            'Generated test case from requirement:\n$requirement\n\n1. Open browser\n2. Navigate to login\n3. Enter credentials\n4. Click login\n5. Verify dashboard',
      );
    } on Exception catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }
}
