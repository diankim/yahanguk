set lock_timeout = '5s';
vacuum (full, analyze) public.world_events;
vacuum (full, analyze) public.world_expeditions;
reset lock_timeout;
