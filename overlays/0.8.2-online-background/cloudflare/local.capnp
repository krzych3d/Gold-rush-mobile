using Workerd = import "/workerd/workerd.capnp";
const config :Workerd.Config = (
  services = [(name = "test", worker = (
    compatibilityDate = "2026-11-01",
    modules = [(name = "worker.mjs", esModule = embed "worker.mjs")],
    bindings = [(name = "RELAY", durableObjectNamespace = (className = "DuelRelay"))],
    durableObjectNamespaces = [(className = "DuelRelay", uniqueKey = "vaultwars-local-qa", enableSql = true)],
    durableObjectStorage = (localDisk = "qa-storage")
  )), (name = "qa-storage", disk = (path = "disk-test", writable = true))],
  sockets = [(name = "local", address = "127.0.0.1:8787", http = (), service = "test")]
);
