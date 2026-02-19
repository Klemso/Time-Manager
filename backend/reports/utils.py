"""
Utility functions for calculating work hours from ClockEntry data
"""
from datetime import datetime, timedelta
from django.db.models import Q
from django.utils import timezone
from time_clock.models import ClockEntry


def calculate_work_hours(clock_entries):
    """
    Calculate total work hours and lateness metrics from a list of clocks.
    """
    total_seconds = 0
    in_timestamps = {}
    days_set = set()
    entries_count = 0
    
    late_days_count = 0
    first_clock_in_per_day = {} 
    
    sorted_entries = clock_entries.order_by('timestamp')
    
    for entry in sorted_entries:
        entries_count += 1
        
        local_time = timezone.localtime(entry.timestamp)
        day_str = local_time.date().isoformat()
        days_set.add(local_time.date())
        
        user_id = entry.user_id
        
        if entry.type == 'IN':
            in_timestamps[user_id] = entry.timestamp
            
            if day_str not in first_clock_in_per_day:
                first_clock_in_per_day[day_str] = {}
            
            if user_id not in first_clock_in_per_day[day_str]:
                first_clock_in_per_day[day_str][user_id] = entry.timestamp
                
                if local_time.hour > 9 or (local_time.hour == 9 and local_time.minute > 0):
                    late_days_count += 1

        elif entry.type == 'OUT' and user_id in in_timestamps:
            duration = entry.timestamp - in_timestamps[user_id]
            total_seconds += duration.total_seconds()
            del in_timestamps[user_id]
    
    total_hours = total_seconds / 3600
    total_minutes = int(total_seconds / 60)
    
    
    all_user_ids = set()
    for day_map in first_clock_in_per_day.values():
        all_user_ids.update(day_map.keys())
    
    is_single_user = len(all_user_ids) == 1
    
    if is_single_user:
        total_days_with_arrival = len(first_clock_in_per_day)
        lateness_rate = 0.0
        if total_days_with_arrival > 0:
            lateness_rate = (late_days_count / total_days_with_arrival) * 100
    else:
        total_arrivals = 0
        for day_map in first_clock_in_per_day.values():
            total_arrivals += len(day_map)
        
        lateness_rate = 0.0
        if total_arrivals > 0:
            lateness_rate = (late_days_count / total_arrivals) * 100
    
    return {
        'total_hours': round(total_hours, 2),
        'total_minutes': total_minutes,
        'entries_count': entries_count,
        'days_worked': len(days_set),
        'lateness_rate': round(lateness_rate, 1)
    }

def calculate_daily_history(clock_entries, start_date, end_date):
    """
    Generate a day-by-day breakdown of work hours for the graph.
    Returns a list of dicts: [{'date': '2023-01-01', 'total_hours': 8.5}, ...]
    """
    history = []
    current_date = start_date
    
    entries_list = list(clock_entries.order_by('timestamp'))
    
    while current_date <= end_date:
        day_entries = [
            e for e in entries_list 
            if e.timestamp.date() == current_date
        ]
        
        
        total_seconds = 0
        in_timestamps = {}
        
        for entry in day_entries:
            user_id = entry.user_id
            if entry.type == 'IN':
                in_timestamps[user_id] = entry.timestamp
            elif entry.type == 'OUT' and user_id in in_timestamps:
                duration = entry.timestamp - in_timestamps[user_id]
                total_seconds += duration.total_seconds()
                del in_timestamps[user_id]
        
        hours = round(total_seconds / 3600, 2)
        
        history.append({
            'date': current_date.isoformat(),
            'total_hours': hours
        })
        
        current_date += timedelta(days=1)
        
    return history


def get_week_range(reference_date=None):
    if reference_date is None:
        reference_date = datetime.now().date()
    elif isinstance(reference_date, datetime):
        reference_date = reference_date.date()
    
    start_of_week = reference_date - timedelta(days=reference_date.weekday())
    end_of_week = start_of_week + timedelta(days=6)
    return start_of_week, end_of_week


def get_month_range(reference_date=None):
    if reference_date is None:
        reference_date = datetime.now().date()
    elif isinstance(reference_date, datetime):
        reference_date = reference_date.date()
    
    start_of_month = reference_date.replace(day=1)
    if reference_date.month == 12:
        end_of_month = reference_date.replace(year=reference_date.year + 1, month=1, day=1) - timedelta(days=1)
    else:
        end_of_month = reference_date.replace(month=reference_date.month + 1, day=1) - timedelta(days=1)
    return start_of_month, end_of_month


def filter_entries_by_period(queryset, period='week', reference_date=None):
    if period == 'week':
        start_date, end_date = get_week_range(reference_date)
    else: 
        start_date, end_date = get_month_range(reference_date)
    
    return queryset.filter(
        timestamp__date__gte=start_date,
        timestamp__date__lte=end_date
    )