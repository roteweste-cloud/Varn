extends RefCounted
## Zuneigung: vier Leute, jeder mit eigenem Tempo und eigenem Widerstand. Nur Konstanten. Bente und Yarel moegen alle, Iven Maenner, Ilune Frauen
## Streit: eine Warnung, und wer danach weiter faellt, geht fuer immer. Finale und Nachspiel kennen das ueber fort_<name>
const STREIT := [
	["geht_brack", "mit:brack & flag:lf_streit_brack & zust:brack<=-20 & !flag:finale", "geht_brack"], ["streit_brack", "mit:brack & flag:k1_ende & zust:brack<=-12 & !flag:finale", "streit_brack"],
	["geht_iven", "mit:iven & flag:lf_streit_iven & zust:iven<=-20 & !flag:finale", "geht_iven"], ["streit_iven", "mit:iven & flag:k1_ende & zust:iven<=-12 & !flag:finale", "streit_iven"],
	["geht_dorrin", "mit:dorrin & flag:lf_streit_dorrin & zust:dorrin<=-20 & !flag:finale", "geht_dorrin"], ["streit_dorrin", "mit:dorrin & flag:k1_ende & zust:dorrin<=-12 & !flag:finale", "streit_dorrin"],
	["geht_bente_g", "mit:bente_g & flag:lf_streit_bente_g & zust:bente_g<=-20 & !flag:finale", "geht_bente_g"], ["streit_bente_g", "mit:bente_g & flag:k1_ende & zust:bente_g<=-12 & !flag:finale", "streit_bente_g"],
	["geht_pippa", "mit:pippa & flag:lf_streit_pippa & zust:pippa<=-20 & !flag:finale", "geht_pippa"], ["streit_pippa", "mit:pippa & flag:k1_ende & zust:pippa<=-12 & !flag:finale", "streit_pippa"],
	["geht_ilune", "mit:ilune & flag:lf_streit_ilune & zust:ilune<=-20 & !flag:finale", "geht_ilune"], ["streit_ilune", "mit:ilune & flag:k1_ende & zust:ilune<=-12 & !flag:finale", "streit_ilune"]]
const LAGER := [
	["l_bente1", "mit:bente_g & flag:pfade1 & zust:bente_g>=8", "l_bente1"], ["l_bente2", "mit:bente_g & flag:lw_bente_g & flag:pfade2", "l_bente2"], ["l_bente3", "mit:bente_g & flag:lb_bente_g & flag:zs_ende & !flag:liebe", "l_bente3"], ["l_bente4", "mit:bente_g & flag:liebe_bente_g & flag:sa_ende", "l_bente4"],
	["l_yarel1", "mit:yarel & flag:sirr_ende & zust:yarel>=8 & !flag:yarel_abende", "l_yarel1"], ["l_yarel2", "mit:yarel & flag:lw_yarel & flag:pfade2", "l_yarel2"], ["l_yarel3", "mit:yarel & flag:lb_yarel & flag:zs_ende & !flag:liebe", "l_yarel3"], ["l_yarel4", "mit:yarel & flag:liebe_yarel & flag:sa_ende", "l_yarel4"],
	["l_iven1", "mit:iven & gestalt:m & flag:pfade1 & zust:iven>=8", "l_iven1"], ["l_iven2", "mit:iven & flag:lw_iven & flag:pfade2", "l_iven2"], ["l_iven3", "mit:iven & flag:lb_iven & flag:zs_ende & !flag:liebe", "l_iven3"], ["l_iven4", "mit:iven & flag:liebe_iven & flag:sa_ende", "l_iven4"],
	["l_ilune1", "mit:ilune & gestalt:w & flag:umbra_ende & zust:ilune>=8", "l_ilune1"], ["l_ilune2", "mit:ilune & flag:lw_ilune & flag:pfade2", "l_ilune2"], ["l_ilune3", "mit:ilune & flag:lb_ilune & flag:zs_ende & !flag:liebe", "l_ilune3"], ["l_ilune4", "mit:ilune & flag:liebe_ilune & flag:sa_ende", "l_ilune4"]]
