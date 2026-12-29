insert into public.world_map_regions values ('deungdo_landing','deungdo'),('lamp_rest','deungdo'),('martial_row','deungdo'),('ash_palace','deungdo'),('pact_court','deungdo'),
 ('mukchang_ferry','mukjeok'),('blank_field','mukjeok'),('reed_ash','gwiheo'),('banyo_village','gwiheo'),('sealed_abyss','abyss'),('ah_root','ahop'),('ah_mill','ahop'),('ah_mid','ahop'),('ah_drain','ahop');
create table yh_case(n serial, uid uuid, note text);
do $$
declare reg text; er int; gd text; dn text; u uuid;
begin
  foreach reg in array array['deungdo_landing','lamp_rest','martial_row','ash_palace','pact_court','mukchang_ferry','blank_field','reed_ash','banyo_village','sealed_abyss'] loop
    foreach er in array array[0,29,30,49,50,79,80,100] loop
      foreach gd in array array['', 'beneath_lamp', 'clear_name', 'name_ward', 'old'] loop
        foreach dn in array array['', 'mdq_6', 'mdq_13', 'mdq_16'] loop
          u := gen_random_uuid();
          insert into world_characters values (u, jsonb_build_object('r', reg), er);
          if gd = 'old' then insert into world_character_statuses values (u, 'clear_name', now() - interval '1 hour');
          elsif gd <> '' then insert into world_character_statuses values (u, gd, now() + interval '1 hour'); end if;
          if dn <> '' then insert into yh_done values (u, dn); end if;
          insert into yh_case(uid, note) values (u, reg||' er'||er||' g'||gd||' d'||dn);
        end loop; end loop; end loop; end loop;
  foreach reg in array array['ah_root','ah_mill','ah_mid','ah_drain'] loop
    foreach dn in array array['none','q60_10','q60_11','q60_13','q60_14'] loop
      foreach gd in array array['', 'ah_turning', 'ah_knot'] loop
        u := gen_random_uuid();
        insert into world_characters values (u, jsonb_build_object('r', reg), 40);
        if gd <> '' then insert into world_character_statuses values (u, gd, now() + interval '1 hour'); end if;
        if dn = 'q60_11' then insert into yh_done values (u,'q60_10'),(u,'q60_11');
        elsif dn = 'q60_13' then insert into yh_done values (u,'q60_10'),(u,'q60_11'),(u,'q60_13');
        elsif dn = 'q60_14' then insert into yh_done values (u,'q60_10'),(u,'q60_11'),(u,'q60_13'),(u,'q60_14');
        elsif dn = 'q60_10' then insert into yh_done values (u,'q60_10'); end if;
        insert into yh_case(uid, note) values (u, 'AHOP '||reg||' done '||dn||' g'||gd);
      end loop; end loop; end loop;
end $$;
create table yh_before as select n, note, public.world_domain_fx(uid) - 'guard_until' fx from yh_case;
