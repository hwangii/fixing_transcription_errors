/*****************************************************************************/
/*REPLICATION PACKAGE CONFIGURATION -- THE ONE PLACE PATHS ARE SET.           */
/*                                                                           */
/*Run by replication/run_machineA.do. A script run on its own loads this     */
/*file itself if $REP_REPO is empty (globals survive `clear all`; tested on  */
/*Stata/MP 15.1, 2026-10-15).                                                */
/*                                                                           */
/*The analysis scripts in CODE/ still carry their own hardcoded data paths.  */
/*Those have NOT been rewritten to use the globals below -- CLAUDE.md asks   */
/*that path changes across files be agreed first. The globals here are used  */
/*by the package's own files and by the preflight check, which confirms that */
/*every frozen input the scripts read exists before anything runs.           */
/*****************************************************************************/

version 15.1

/*ONE BLOCK PER MACHINE. A machine with no block stops here, rather than     */
/*running with paths that silently point at nothing.                         */
if c(hostname) == "ARTS-ECON-CM" {
	global REP_MACHINE "A"
	global REP_REPO    "D:/repos/fixing_transcription_errors"
	global REP_PAPER   "D:/repos/6638fa0fd89fbec05130caeb"
	global REP_SNU     "D:/SNU ECON Dropbox/sam hwang"
	global REP_F       "F:"
}
else if c(hostname) == "ARTS-ECON-SHSRV" {
	/*MACHINE B: DEAGLAN'S LINKAGE PACKAGE. CODE IS THIS REPO'S LINKAGE/code; */
	/*DATA STAYS IN HIS FOLDER ON F:, WHICH NOW HOLDS DATA ONLY. LINKAGE'S OWN */
	/*paths.do READS $ROOT (DATA) AND $LCODE (CODE), SET HERE FROM THESE.     */
	global REP_MACHINE "B"
	global REP_REPO    "F:/github_repos/fixing_transcription_errors"
	global REP_PAPER   "F:/github_repos/6638fa0fd89fbec05130caeb"
	global REP_LINK    "F:/Deaglan/Census_Transcriptions"
	global ROOT        "$REP_LINK"
	global LCODE       "$REP_REPO/LINKAGE/code"
}
else {
	display as error "replication/config.do: no paths for machine `c(hostname)'."
	display as error "Add a block for it at the top of this file."
	exit 198
}

global REP_RESULTS "$REP_REPO/replication/results"
adopath ++ "$REP_REPO/replication/stata"

/*MACHINE A: THE 50 ANCESTRY-FAMILYSEARCH STATE FILES THAT                  */
/*CODE/make_balance_exhibits.do READS, AS $REP_F/fixing_transcription_errors/ */
/*DATA/INTERMEDIATE/merged_<name>1940.dta. ONE LIST, SO run_machineA.do'S    */
/*PREFLIGHT AND THE SCRIPT CANNOT DISAGREE. ALASKA HAS NO FILE.              */
global REP_A_STATES "alabama arizona arkansas california colorado connecticut delaware district_of_columbia florida georgia hawaii idaho illinois indiana iowa kansas kentucky louisiana maine maryland massachusetts michigan minnesota mississippi missouri montana nebraska nevada new_hampshire new_jersey new_mexico new_york north_carolina north_dakota ohio oklahoma oregon pennsylvania rhode_island south_carolina south_dakota tennessee texas utah vermont virginia washington west_virginia wisconsin wyoming"

/*MACHINE A: WHICH 1930-1940 ABE EXACT LINK FILES THE PAPER USES (2026-12-16).*/
/*Each tag names $REP_SNU/enum_date/DATA/INTERMEDIATE/                       */
/*link1930_1940_<tag>_noraceblock0.dta. Every script that builds a paper     */
/*exhibit from links reads these, so the version is set here once.           */
/*  v26 (the paper from 2026-12-16; author's choice): inputs rebuilt with    */
/*      abeclean 0.26 (MATCHING/_v26_run.do, _v26_fs_run.do, _v26_fs_e_run.do)*/
/*      "after" = our names on 1940 TARGET records only, Ancestry's elsewhere.*/
/*  pre_v26: the files of the draft until 2026-12-16 (pre-0.25 'marshall'    */
/*      cleaning defect; "after" = our names on every 1940 record).          */
/*To reproduce the earlier draft: global REP_LINKS pre_v26 before running.   */
if `"$REP_LINKS"' == "" global REP_LINKS "v26"
if `"$REP_LINKS"' == "v26" {
	global REP_LINK_OLD  "v26_cleaned"
	global REP_LINK_NEW  "v26_mltgt1940_cleaned"
	global REP_LINK_FS12 "v26_fs1930_1940_cleaned"
	global REP_LINK_FS30 "v26_fs1930_cleaned"
	global REP_LINK_FS40 "v26_fstgt1940_cleaned"
}
else if `"$REP_LINKS"' == "pre_v26" {
	global REP_LINK_OLD  "ans_cleaned"
	global REP_LINK_NEW  "true_cleaned"
	global REP_LINK_FS12 "fs1930_1940_cleaned"
	global REP_LINK_FS30 "fs1930_cleaned"
	global REP_LINK_FS40 "fs1940_cleaned"
}
else {
	display as error `"replication/config.do: REP_LINKS must be v26 or pre_v26, not "$REP_LINKS""'
	exit 198
}
/*WHICH VERSION THE REP_LINK_* TAGS ABOVE WERE SET FOR. SCRIPTS RUN ON THEIR */
/*OWN RELOAD THIS FILE WHEN $REP_LINKS NO LONGER MATCHES IT (A SESSION THAT  */
/*CHANGED REP_LINKS AFTER LOADING IT WOULD OTHERWISE KEEP THE OLD TAGS).    */
global REP_LINKS_SET "$REP_LINKS"

/*`version` SET IN A DO-FILE REVERTS WHEN THAT FILE ENDS, SO THE ONE ABOVE  */
/*COVERS ONLY THIS FILE. run_machineA.do SETS IT FOR THE SCRIPTS. Results    */
/*were produced on Stata/MP 15.1; record what this run uses.                */
display as text "config: machine $REP_MACHINE (`c(hostname)'), Stata `c(stata_version)' `c(edition_real)', `c(current_date)' `c(current_time)'"
display as text "config: links $REP_LINKS (before $REP_LINK_OLD, after $REP_LINK_NEW)"
