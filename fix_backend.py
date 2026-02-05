import re

# Read the file
with open(r'C:\Users\Hi\Desktop\aiRust\backend\src\main.rs', 'r', encoding='utf-8') as f:
    content = f.read()

# Fix all is_authorized calls from (&headers, &state.auth_token) to (&state, &headers)
content = re.sub(
    r'is_authorized\(&headers, &state\.auth_token\)',
    r'is_authorized(&state, &headers)',
    content
)

# Fix log_audit calls with 6 arguments to 5 arguments
# Remove .to_string() from action and resource parameters
content = re.sub(
    r'log_audit\(\s*&state,\s*"(\w+)"\.to_string\(\),\s*"(\w+)"\.to_string\(\),\s*"(\w+)"\.to_string\(\),',
    r'log_audit(\n        &state,\n        "\1",\n        "\2",',
    content
)

# Write back
with open(r'C:\Users\Hi\Desktop\aiRust\backend\src\main.rs', 'w', encoding='utf-8') as f:
    f.write(content)

print("Fixed all authorization and logging calls")
