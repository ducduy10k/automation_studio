/// Kinds of external plugins that the IDE can load.
enum PluginType {
  /// A native shared library (.so / .dll / .dylib) exposed through a C ABI.
  native,

  /// A Java archive (.jar) executed by a local JVM.
  java,

  /// A Dart package placed in the plugins folder.
  dart,
}
