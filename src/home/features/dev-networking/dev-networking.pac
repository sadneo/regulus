function FindProxyForURL(url, host) {
  var normalized = host.toLowerCase().replace(/\.$/, "");
  var suffix = ".dev.localhost";
  if (normalized.length > suffix.length && normalized.endsWith(suffix)) {
    return "SOCKS5 @socksEndpoint@";
  }
  // Babel dev stacks (e.g. local Supabase) take random ports from Linux's ephemeral range,
  // and OAuth providers only redirect to raw 127.0.0.1. Fall back to Waka when the tunnel is off.
  var port = Number((/^[a-z]+:\/\/[^\/]*:(\d+)/i.exec(url) || [])[1]);
  if (normalized === "127.0.0.1" && port >= 32768 && port <= 60999) {
    return "SOCKS5 @socksEndpoint@; DIRECT";
  }
  return "DIRECT";
}
