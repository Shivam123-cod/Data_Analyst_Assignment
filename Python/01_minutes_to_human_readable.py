def minutes_to_human_readable(total_minutes: int) -> str:
    if total_minutes < 0:
        return "Please enter a non-negative number of minutes."

    hours = total_minutes // 60
    minutes = total_minutes % 60

    parts = []

    if hours > 0:
        hour_label = "hr" if hours == 1 else "hrs"
        parts.append(f"{hours} {hour_label}")

    if minutes > 0 or hours == 0:
        minute_label = "minute" if minutes == 1 else "minutes"
        parts.append(f"{minutes} {minute_label}")

    return " ".join(parts)


if __name__ == "__main__":
    try:
        user_input = int(input("Enter total minutes: ").strip())
        print(minutes_to_human_readable(user_input))
    except ValueError:
        print("Invalid input. Please enter an integer value.")
