import os

/// Log diagnosis. Baca dengan:
///   log show --last 10m --predicate 'subsystem == "local.cliphistory.app"'
public enum Log {
    public static let paste = Logger(subsystem: "local.cliphistory.app", category: "paste")
}
