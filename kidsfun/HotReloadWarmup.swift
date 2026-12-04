// Deliberately empty: `make hotreload` rewrites this file with identical bytes right after launch. InjectionLite drops
// the first file save it sees while it finds the build log, so this throwaway save goes first and no real edit is lost.
enum HotReloadWarmup {}
