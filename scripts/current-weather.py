"""One bounded Open-Meteo request sequence for a manually selected city."""
import json
import sys
import urllib.parse
import urllib.request


def fetch(url, **params):
    with urllib.request.urlopen(url + "?" + urllib.parse.urlencode(params), timeout=8) as response:
        return json.loads(response.read(65536))


def forecast(city, detailed=False):
    matches = fetch("https://geocoding-api.open-meteo.com/v1/search", name=city, count=1)
    place = matches["results"][0]
    options = {}
    if detailed:
        options = dict(timezone="auto", forecast_days=5,
                       daily="sunrise,sunset,temperature_2m_max,weather_code,precipitation_probability_max,wind_speed_10m_max",
                       hourly="temperature_2m,weather_code,relative_humidity_2m,apparent_temperature")
    weather = fetch("https://api.open-meteo.com/v1/forecast", latitude=place["latitude"],
                    longitude=place["longitude"], current="temperature_2m", **options)
    result = {"city": place["name"], "celsius": float(weather["current"]["temperature_2m"])}

    if detailed:
        result.update(daily=weather["daily"], hourly=weather["hourly"],
                      offset=weather["utc_offset_seconds"])
    return result

if __name__ == "__main__":
    try:
        print(json.dumps(forecast(sys.argv[1].strip()[:100], detailed=True), allow_nan=False))
    except (OSError, KeyError, ValueError, IndexError, TypeError):
        print("{}")
