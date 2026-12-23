/// Copy shown to the user about a failure.
struct UserMessage: Equatable {
    let title: String
    let detail: String
}

/// Emptiness is a property of loaded content, because each screen words it differently.
enum LoadState<Value> {
    case loading
    case loaded(Value)
    case failed(UserMessage)
}
