# Luau Coding Standards

## 1. Variables and Parameters

-   Use PascalCase for variables and parameters.
-   Do not use underscores (`_`) in variable or parameter names.
-   Declare a maximum of two variables per declaration.

``` lua
local Nearest, Distance = nil, math.huge
```

## 2. Constants

-   Use UPPERCASE for constants.
-   Separate words with underscores (`_`).
-   Collect constants in a local `HIDDEN_SETTINGS` table.

``` lua
local HIDDEN_SETTINGS = {} do
    HIDDEN_SETTINGS.MAX_DISTANCE = 1000
    HIDDEN_SETTINGS.DEFAULT_SPEED = 16
end
```

## 3. Environment

Declare the environment exactly as follows:

``` lua
local _ENV = (getgenv or getrenv or getfenv)()
```

-   All keys indexed through `_ENV` must use UPPERCASE.

``` lua
_ENV.MY_VALUE = 100
local MyValue = _ENV.MY_VALUE
```

## 4. Module Creator

Create modules using an immediately invoked function expression (IIFE).

``` lua
Module.EnemiesModule = (function()
    local EnemiesModule = {}

    -- Module logic

    return EnemiesModule
end)()
```

### Function organization

-   Use `Module:FunctionName(...)` for methods that need `self`.
-   Use `Module.FunctionName(...)` for exported functions that are
    passed directly as callbacks or used with `task.spawn`, `pcall`, and
    similar APIs.
-   Local functions may be declared inside the module.
-   Do not declare global functions.

``` lua
local function UpdateEnemies()
    -- Update logic
end

EnemiesModule.UpdateEnemies = UpdateEnemies
task.spawn(EnemiesModule.UpdateEnemies)
```

## 5. Table Construction

Create an empty table first, then assign its fields inside a `do` block.

**Good:**

``` lua
local MyTable = {} do
    MyTable.Name = "Op"
    MyTable.Value = 100
end
```

**Avoid:**

``` lua
local MyTable = {
    Name = "Op",
    Value = 100
}
```

## 6. Table Indexing

Include spaces inside square brackets when indexing with a key.

**Good:**

``` lua
MyTable.Value = 5

if MyTable[ Opcode ] then
    -- Logic
end
```

**Avoid:**

``` lua
if MyTable[Opcode] then
    -- Logic
end
```

## 7. Early Return

Use one-line guard clauses to exit early when a condition is not met.

**Good:**

``` lua
if not IsAlive then return end
if not Value then return end
```

**Avoid:**

``` lua
if not IsAlive then
    return
end
```

## 8. Iteration

-   Do not use `pairs()` or `ipairs()`.
-   Use Luau generalized iteration.
-   Use `for _, Value in Collection do` when the index or key is not
    needed.

**Good:**

``` lua
for _, Value in Collection do
    print(Value)
end
```

**Avoid:**

``` lua
for _, Value in pairs(Collection) do
    print(Value)
end

for Index, Value in ipairs(Collection) do
    print(Value)
end
```

## 9. Early Continue

Use `continue` to skip the current iteration when an item does not meet
the required conditions. Prefer an early `continue` for long conditions
or when it avoids unnecessary nesting.

**Good:**

``` lua
for _, Enemy in Enemies do
    if not Enemy:IsA("Model") or not Enemy:FindFirstChild("Humanoid") then continue end

    -- Process valid enemy
end
```

## 10. String Formatting

-   Do not concatenate strings with `..`.
-   Use backtick strings and `{}` placeholders for interpolation,
    according to the project's supported formatter.

**Good:**

``` lua
local Message = `Hello my name is {MyName}.`
```

**Avoid:**

``` lua
local Message = "Hello my name is " .. MyName .. "."
```

## 11. Module Naming

Choose the suffix according to the module's responsibility. Use
PascalCase.

-   `{Name}Manager` for modules responsible for managing, coordinating,
    or controlling a system.
-   `{Name}Module` for general-purpose modules or modules that group
    domain-specific functionality.

Examples:

``` lua
Module.EnemiesManager = (function()
    local EnemiesManager = {}

    return EnemiesManager
end)()

Module.EnemiesModule = (function()
    local EnemiesModule = {}

    return EnemiesModule
end)()
```

## 12. Shared Module and Cache Tables

Declare `Module` and `Cache` together outside the module IIFEs.

``` lua
local Module, Cache = {}, {}

Module.EnemiesModule = (function()
    local EnemiesModule = {}

    -- Module logic

    return EnemiesModule
end)()
```

-   `Module` stores the exported modules.
-   `Cache` stores cached data that may be shared between modules.
-   Do not redeclare `Module` or `Cache` inside an IIFE.
