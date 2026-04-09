def remove_duplicates_loop(text: str) -> str:
    unique_chars = ""

    for ch in text:
        if ch not in unique_chars:
            unique_chars += ch

    return unique_chars


if __name__ == "__main__":
    user_input = input("Enter a string: ")
    print("Unique string:", remove_duplicates_loop(user_input))
