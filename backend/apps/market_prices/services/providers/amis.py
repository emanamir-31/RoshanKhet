import logging
import re
import time
from datetime import timedelta

import requests
from bs4 import BeautifulSoup
from django.utils import timezone
from requests.adapters import HTTPAdapter
from urllib3.util.retry import Retry

from .base import MandiPriceProvider

logger = logging.getLogger(__name__)


class AMISPriceProvider(MandiPriceProvider):
    base_url = "http://www.amis.pk/ViewPrices.aspx?commodityId=1&searchType=0"
    source = "AMIS"

    def __init__(self, session=None, timeout=30, lookback_days=14, request_delay=0.8):
        self.session = session or requests.Session()
        self.timeout = timeout
        self.lookback_days = lookback_days
        self.request_delay = request_delay
        self.session.headers.update({
            "User-Agent": "Mozilla/5.0 (compatible; RoshanKhet/1.0; +https://www.amis.pk/)"
        })
        if session is None:
            retry = Retry(total=2, connect=2, read=2, backoff_factor=0.5,
                          status_forcelist=(429, 500, 502, 503, 504),
                          allowed_methods=frozenset(("GET", "POST")))
            self.session.mount("http://", HTTPAdapter(max_retries=retry))
            self.session.mount("https://", HTTPAdapter(max_retries=retry))

    @staticmethod
    def clean_number(value):
        if not value:
            return None
        value = value.strip().replace(",", "")
        if value.upper() in ("-", "N/A", "NA"):
            return None
        try:
            return float(value)
        except (TypeError, ValueError):
            return None

    @staticmethod
    def select_price(record):
        if record["fqp"] is not None:
            return record["fqp"], "FQP"
        if record["min_price"] is not None and record["max_price"] is not None:
            return (record["min_price"] + record["max_price"]) / 2, "MIN_MAX_MIDPOINT"
        if record["min_price"] is not None:
            return record["min_price"], "MIN"
        if record["max_price"] is not None:
            return record["max_price"], "MAX"
        return None, None

    @staticmethod
    def build_payload(soup, date_string):
        payload = {
            node.get("name"): node.get("value", "")
            for node in soup.find_all("input", type="hidden") if node.get("name")
        }
        payload.update({
            "ctl00$cphPage$DateTextBox": date_string,
            "ctl00$cphPage$ReminderButton": "Show prices",
            "__EVENTTARGET": "",
            "__EVENTARGUMENT": "",
        })
        return payload

    @classmethod
    def parse_markets(cls, html):
        soup = BeautifulSoup(html, "html.parser")
        markets = {}
        for row in soup.find_all("tr"):
            cells = [cell.get_text(" ", strip=True) for cell in row.find_all(("td", "th"), recursive=False)]
            if not cells:
                continue
            match = re.match(r"^(\d+)\s+(.+)$", cells[0])
            if not match:
                continue
            name = match.group(2).strip()
            normalized_name = cls.normalize_market_name(name)
            markets.setdefault(normalized_name, {
                "source_market_id": int(match.group(1)),
                "name": name,
                "normalized_name": normalized_name,
                "source": cls.source,
            })
        return sorted(markets.values(), key=lambda item: item["normalized_name"])

    @staticmethod
    def normalize_market_name(value):
        return re.sub(r"\s+", " ", value).strip().casefold()

    @classmethod
    def parse_prices(cls, html, price_date):
        soup = BeautifulSoup(html, "html.parser")
        records = []
        for row in soup.find_all("tr"):
            cells = [cell.get_text(" ", strip=True) for cell in row.find_all(("td", "th"), recursive=False)]
            if len(cells) != 6:
                continue
            match = re.match(r"^(\d+)\s+(.+)$", cells[0])
            if not match:
                continue
            record = {
                "market_id": int(match.group(1)),
                "market": match.group(2).strip(),
                "commodity": "Wheat",
                "price_date": price_date,
                "min_price": cls.clean_number(cells[2]),
                "max_price": cls.clean_number(cells[3]),
                "fqp": cls.clean_number(cells[4]),
                "quantity": cls.clean_number(cells[5]),
            }
            price, price_type = cls.select_price(record)
            if price is None:
                continue
            record.update(latest_price=price, price_type=price_type)
            records.append(record)
        return records

    def scrape_date(self, date):
        initial = self.session.get(self.base_url, timeout=self.timeout)
        initial.raise_for_status()
        initial_soup = BeautifulSoup(initial.text, "html.parser")
        response = self.session.post(
            self.base_url,
            data=self.build_payload(initial_soup, date.strftime("%m/%d/%Y")),
            timeout=self.timeout,
        )
        response.raise_for_status()
        response_soup = BeautifulSoup(response.text, "html.parser")
        date_input = response_soup.find("input", attrs={"name": "ctl00$cphPage$DateTextBox"})
        if date_input and date_input.get("value") != date.strftime("%m/%d/%Y"):
            logger.warning("AMIS did not honor requested date %s (returned %s)", date, date_input.get("value"))
            return []
        return self.parse_prices(response.text, date)

    def fetch_prices_for_date(self, date):
        return self.scrape_date(date)

    def fetch_markets_for_date(self, date):
        initial = self.session.get(self.base_url, timeout=self.timeout)
        initial.raise_for_status()
        initial_soup = BeautifulSoup(initial.text, "html.parser")
        response = self.session.post(self.base_url,data=self.build_payload(initial_soup,date.strftime("%m/%d/%Y")),timeout=self.timeout)
        response.raise_for_status()
        return self.parse_markets(response.text)

    def fetch_ingestion_prices_for_date(self, date):
        return [self.to_ingestion_record(item) for item in self.fetch_prices_for_date(date)]

    def discover_available_date_range(self, max_probes=80):
        today = timezone.localdate(); probes = 0; cache = {}
        def probe_week(anchor):
            nonlocal probes
            found = []
            for offset in range(7):
                if probes >= max_probes: break
                day = anchor + timedelta(days=offset)
                if day > today: break
                if day not in cache:
                    cache[day] = self.fetch_prices_for_date(day); probes += 1
                    if self.request_delay: time.sleep(self.request_delay)
                if cache[day]: found.append(day)
            return min(found) if found else None
        first_found = probe_week(today - timedelta(days=6))
        if first_found is None: return {"earliest":None,"latest":None,"probes":probes,"confirmed":False}
        newest = max(day for day,records in cache.items() if records)
        oldest = first_found; older_empty = None; years = 1
        while probes < max_probes:
            anchor = today - timedelta(days=365 * years)
            found = probe_week(anchor)
            if found: oldest = min(oldest, found); years *= 2
            else:
                older_empty = anchor; break
        if older_empty:
            low, high = older_empty, oldest
            while (high-low).days > 31 and probes < max_probes:
                mid = low + (high-low)//2
                found = probe_week(mid)
                if found: oldest = min(oldest,found); high=mid
                else: low=mid
            cursor=low
            while cursor<=oldest and probes<max_probes:
                if cursor not in cache:
                    cache[cursor]=self.fetch_prices_for_date(cursor); probes+=1
                    if self.request_delay: time.sleep(self.request_delay)
                cursor+=timedelta(days=1)
            candidates=[day for day,records in cache.items() if records]
            if candidates: oldest=min(candidates)
            confirmed=cursor>oldest
        else: confirmed=False
        return {"earliest":oldest,"latest":newest,"probes":probes,"confirmed":confirmed}

    def fetch_markets(self):
        markets = self.fetch_markets_for_date(timezone.localdate())
        logger.info("AMIS markets discovered: %s", len(markets))
        return markets

    def fetch_latest_wheat_prices(self):
        logger.info("AMIS scrape started")
        latest = {}
        start_date = timezone.localdate()
        for offset in range(self.lookback_days + 1):
            day = start_date - timedelta(days=offset)
            try:
                records = self.scrape_date(day)
                logger.info("AMIS date checked: %s; markets received: %s", day, len(records))
            except requests.RequestException as exc:
                logger.warning("AMIS request failed for %s: %s", day, exc)
                continue
            except Exception:
                logger.exception("AMIS parsing failed for %s", day)
                continue
            for record in records:
                latest.setdefault(self.normalize_market_name(record["market"]), record)
            if self.request_delay and offset < self.lookback_days:
                time.sleep(self.request_delay)
        if not latest:
            logger.warning("No valid AMIS prices found; existing database prices retained")
        logger.info("AMIS scrape completed: %s markets", len(latest))
        return sorted(latest.values(), key=lambda item: item["market"].lower())

    def fetch_prices(self):
        return [self.to_ingestion_record(item) for item in self.fetch_latest_wheat_prices()]

    def to_ingestion_record(self, item):
        market_name = item["market"]
        return {
            "commodity_slug": "wheat",
            "commodity_name": "Wheat",
            "category": "Crop",
            "unit": "PKR/100kg",
            "market_external_id": f"AMIS:{item['market_id']}",
            "market_name": market_name,
            "city": market_name,
            "district": market_name,
            "province": "Punjab",
            "price_date": item["price_date"].isoformat(),
            "source": self.source,
            "source_reference": self.base_url,
            "min_price": item["min_price"],
            "max_price": item["max_price"],
            "average_price": item["latest_price"],
            "fqp": item["fqp"],
            "quantity": item["quantity"],
            "price_type": item["price_type"],
        }
