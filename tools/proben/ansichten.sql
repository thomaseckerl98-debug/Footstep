do $t$ declare p record; f text; out text := ''; t0 timestamptz; ms numeric; n int := 0; begin
for p in select id, character_name from profiles where character_name is not null loop
 perform set_config('request.jwt.claims', json_build_object('sub', p.id, 'role','authenticated')::text, true);
 foreach f in array string_to_array('ai_status,amt_status,angriff_optionen,anwerbung_info,beruf_hilfe,berufe_liste,bauauftrag_info,koennen_laden,beschaeftigung_status,dipl_orte,dorf_bauliste,dorf_bilanz,dorf_einzug_info,dorf_gaeste,dorf_log,dorf_rangliste,dorf_vorschlaege,einfuehrung_status,fehden_aktiv,get_inventory,get_journal,get_my_character,get_my_reputation,get_my_residents,get_my_village,get_people_notes,get_village_state,get_world_map,gilde_brett,gilde_schatten,gilde_spieler_liste,gilde_status,handel_status,herrschaft_status,herrscher_info,heute,hilfe_info,hinweise_status,hochzeit_status,kampf_werte,krieg_uebersicht,lehen_status,lehen_uebersicht,mein_gegruendetes_reich,news_postfach,ort_besuch,politische_lage,quest_board,quest_list,reich_einladen_kandidaten,reiche_status,reise_ziele,ruhm_info,schlacht_status,schlacht_verbuendete,spieler_auszeichnungen,startregion_info,ui_zustand,umzug_offen,welt_karte,welt_unterwegs',',') loop
  begin t0 := clock_timestamp(); execute format('select count(*) from %I()', f); n := n+1; ms := extract(epoch from clock_timestamp()-t0)*1000;
   if ms > 700 then out := out || format(E'\nLANGSAM %s %s %s ms', p.character_name, f, round(ms)); end if;
  exception when others then out := out || format(E'\nFEHLER %s %s: %s', p.character_name, f, sqlerrm); end;
 end loop; end loop;
raise exception 'Aufrufe % %', n, out; end $t$;
