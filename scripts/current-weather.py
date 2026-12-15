"""One bounded Open-Meteo request sequence for a manually selected city."""
import json
import sys
import urllib.parse
import urllib.request


def fetch(url, **params):
    with urllib.request.urlopen(url + "?" + urllib.parse.urlencode(params), timeout=8) as response:
        return json.loads(response.read(65536))


def forecast(city):
    matches = fetch("https://geocoding-api.open-meteo.com/v1/search", name=city, count=1)
    place = matches["results"][0]
    weather = fetch("https://api.open-meteo.com/v1/forecast", latitude=place["latitude"],
                    longitude=place["longitude"], current="temperature_2m")
    return {"city": place["name"], "celsius": float(weather["current"]["temperature_2m"])}


if __name__ == "__main__":
    try:
        print(json.dumps(forecast(sys.argv[1].strip()[:100]), allow_nan=False))
    except (OSError, KeyError, ValueError, IndexError, TypeError):
        print("{}")
