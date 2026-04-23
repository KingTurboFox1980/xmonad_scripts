import re
import sys

def main(xmonad_path, output_path):
    """
    Reads an xmonad.hs file, extracts keybinds, and writes them to a text file.

    Args:
        xmonad_path (str): Path to the xmonad.hs file.
        output_path (str): Path to the output text file.
    """
    try:
        with open(xmonad_path, 'r') as f:
            content = f.read()
    except FileNotFoundError:
        print(f"Error: The file '{xmonad_path}' was not found.")
        sys.exit(1)

    # Dictionary to map Haskell modifier and key names to their string representations.
    key_map = {
        "modm": "Super",
        "shiftMask": "Shift",
        "controlMask": "Ctrl",
        "mod1Mask": "Alt",
        "xK_space": "space",
        "xK_q": "q",
        "xK_w": "w",
        "xK_e": "e",
        "xK_r": "r",
        "xK_t": "t",
        "xK_v": "v",
        "xK_minus": "Keypad -",
        "xK_slash": "Keypad Divide",
        "xK_asterisk": "Keypad *",
        "xK_Escape": "Escape",
        "xK_m": "M",
        # For arrow keys
        "xK_Up": "Up",
        "xK_Down": "Down",
        "xK_Left": "Left",
        "xK_Right": "Right",
    }

    # Regular expression to find keybinds in the format ((mod, key), action)
    keybind_pattern = re.compile(
        r'\(\s*\((.*?)\)\s*,\s*([\w]+|spawn\s+[\'"](.+?)[\'"])\s*\)', re.DOTALL
    )

    extracted_keybinds = []
    matches = keybind_pattern.finditer(content)

    for match in matches:
        modifiers_str = match.group(1)
        action_str = match.group(2)
        
        # Determine the action description
        if action_str.startswith('spawn'):
            action_desc = match.group(3)
        else:
            action_desc = action_str
            # Simple mapping for common XMonad actions
            if 'kill' in action_desc:
                action_desc = 'Kill Client'
            elif 'restart' in action_desc:
                action_desc = 'Restart XMonad'
            elif 'togglePolybar' in action_desc:
                action_desc = 'Show / Hide Polybar'

        # Process modifiers
        modifiers = []
        # Split by .|. to handle multiple modifiers
        for part in modifiers_str.split('.|.'):
            part = part.strip()
            if part in key_map:
                modifiers.append(key_map[part])
            # Handle single key without modifiers
            elif part.startswith('xK_') and part in key_map:
                continue
            elif part == '':
                continue
            else:
                modifiers.append(part)

        # Get the final key from the end of the modifiers string
        key_name_match = re.search(r'xK_(\w+)$', modifiers_str.replace('.|.', ''))
        key_name = key_name_match.group(1) if key_name_match else modifiers_str

        # Format the keybind string
        formatted_modifiers = " + ".join(modifiers)
        key_formatted = key_map.get(f'xK_{key_name}', key_name)

        if formatted_modifiers:
            keybind_string = f"{formatted_modifiers} + {key_formatted}"
        else:
            keybind_string = key_formatted

        extracted_keybinds.append(f"{keybind_string} = {action_desc}")

    # Write the keybinds to the output file
    try:
        with open(output_path, 'w') as f:
            for line in extracted_keybinds:
                f.write(line + '\n')
        print(f"Successfully wrote {len(extracted_keybinds)} keybinds to '{output_path}'")
    except IOError as e:
        print(f"Error: Could not write to file '{output_path}'. {e}")
        sys.exit(1)

if __name__ == "__main__":
    if len(sys.argv) != 3:
        print("Usage: python extract_keybinds.py <path_to_xmonad.hs> <path_to_output_file>")
        sys.exit(1)
    
    xmonad_file = sys.argv[1]
    output_file = sys.argv[2]
    main(xmonad_file, output_file)
