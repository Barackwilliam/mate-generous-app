from django import template

register = template.Library()


@register.filter
def tsh(value):
    """5000 -> "5,000" whatever the active locale says."""
    try:
        return f"{round(float(value)):,}"
    except (TypeError, ValueError):
        return value
