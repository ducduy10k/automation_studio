/// A message sent or received over the Chrome DevTools Protocol.
class CdpMessage {
  const CdpMessage({
    this.id,
    this.method,
    this.params,
    this.result,
    this.error,
  });

  final int? id;
  final String? method;
  final Map<String, dynamic>? params;
  final Map<String, dynamic>? result;
  final CdpError? error;

  bool get isResponse => id != null && method == null;
  bool get isEvent => id == null && method != null;

  factory CdpMessage.command({
    required int id,
    required String method,
    Map<String, dynamic>? params,
  }) {
    return CdpMessage(
      id: id,
      method: method,
      params: params,
    );
  }

  factory CdpMessage.fromJson(Map<String, dynamic> json) {
    return CdpMessage(
      id: json['id'] as int?,
      method: json['method'] as String?,
      params: json['params'] == null
          ? null
          : Map<String, dynamic>.from(json['params'] as Map),
      result: json['result'] == null
          ? null
          : Map<String, dynamic>.from(json['result'] as Map),
      error: json['error'] == null
          ? null
          : CdpError.fromJson(Map<String, dynamic>.from(json['error'] as Map)),
    );
  }

  Map<String, dynamic> toJson() {
    final map = <String, dynamic>{};
    if (id != null) map['id'] = id;
    if (method != null) map['method'] = method;
    if (params != null) map['params'] = params;
    if (result != null) map['result'] = result;
    if (error != null) map['error'] = error!.toJson();
    return map;
  }
}

/// CDP error response.
class CdpError {
  const CdpError({required this.code, required this.message, this.data});

  final int code;
  final String message;
  final Map<String, dynamic>? data;

  factory CdpError.fromJson(Map<String, dynamic> json) {
    return CdpError(
      code: json['code'] as int,
      message: json['message'] as String,
      data: json['data'] == null
          ? null
          : Map<String, dynamic>.from(json['data'] as Map),
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'message': message,
        if (data != null) 'data': data,
      };

  @override
  String toString() => 'CdpError($code): $message';
}
