"""Money helpers. Amounts are exact decimal rupees (Decimal, never float).

Floats can't hold most decimals exactly (0.1 + 0.2 == 0.30000000000000004),
so every amount inside the server is a Decimal, and the database column is
NUMERIC(10,2). Floats appear only at the very edge, when JSON is written.
"""

from decimal import ROUND_HALF_UP, Decimal

TWO_PLACES = Decimal("0.01")


def to_rupees(value: Decimal | int) -> Decimal:
    """Round to 2 decimal places, half up like a shop bill: 99.999 -> 100.00.

    Also gives both databases the same shape: Postgres returns an empty
    SUM as Decimal("0"), SQLite as Decimal("0.00"); both become 0.00 here.
    """
    return Decimal(value).quantize(TWO_PLACES, rounding=ROUND_HALF_UP)


def rupees_to_json(value: Decimal) -> int | float:
    """The JSON number for an amount: 350.00 -> 350, 450.50 -> 450.5.

    Whole rupees go out as integers, matching docs/API.md. A float is safe
    for the rest: any number with at most 15 significant digits survives the
    trip to float and back unchanged, and our amounts are far below that.
    """
    if value == value.to_integral_value():
        return int(value)
    return float(value)


def format_inr(value: Decimal | int) -> str:
    """Indian rupees for people: 120000 -> "₹1,20,000", 450.5 -> "₹450.50".

    Indian grouping puts the last 3 digits together, then groups of 2
    (lakh, crore), unlike the Western 3-3-3. The decimals are shown only
    when they aren't zero.
    """
    amount = to_rupees(value)
    sign = "-" if amount < 0 else ""
    whole, decimals = f"{abs(amount):.2f}".split(".")
    if len(whole) > 3:
        head, tail = whole[:-3], whole[-3:]
        groups = []
        while len(head) > 2:
            groups.insert(0, head[-2:])
            head = head[:-2]
        if head:
            groups.insert(0, head)
        whole = ",".join(groups) + "," + tail
    return f"{sign}₹{whole}" + (f".{decimals}" if decimals != "00" else "")
