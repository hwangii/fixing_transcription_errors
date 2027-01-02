/*HOW OFTEN THE MODEL REPRODUCES THE HUMAN NAME ON RECORDS WHERE THE TWO      */
/*HUMAN TRANSCRIPTIONS AGREE. COMPANION TO                                    */
/*compute_model_agreement_on_discordant.do: SAME FILES, SAME 49 JURISDICTIONS,*/
/*SAME FIELDS (namefrst_ml, namelast_ml_ditto), SAME "HUMAN-COMPLETE" RULE.   */
/*                                                                            */
/*READ-ONLY. TOUCHES NO PROJECT FILE AND WRITES NO .dta.                      */
/*                                                                            */
/*DENOMINATOR: EVERY RECORD WITH ALL FOUR HUMAN NAME FIELDS NON-EMPTY AND     */
/*BOTH NAMES EQUAL ACROSS ANCESTRY AND FAMILYSEARCH. REQUIRING NON-EMPTY      */
/*FIELDS MATTERS: STATA SCORES ""=="" AS TRUE, SO WITHOUT IT A RECORD BLANK   */
/*IN BOTH TRANSCRIPTIONS WOULD COUNT AS "CONCORDANT".                         */
/*THE MODEL IS *NOT* REQUIRED TO HAVE PRODUCED OUTPUT: "NO USABLE MODEL       */
/*OUTPUT" IS ITS OWN CELL, SO THE CELLS PARTITION THE DENOMINATOR EXACTLY.    */
/*THAT CELL IS SPLIT IN TWO -- THE MODEL GAVE ONE OF THE TWO NAMES, OR        */
/*NEITHER -- BECAUSE MOST INCOMPLETE OUTPUT IS ONE NAME MISSING, NOT BOTH     */
/*(CODEX REVIEW 2027-01-01).                                                  */
/*                                                                            */
/*CAVEAT FOR ANYONE QUOTING THESE: THE MODEL'S TRAINING LABELS ARE DRAWN FROM */
/*CONCORDANT RECORDS, SO THIS IS NOT AN OUT-OF-SAMPLE RATE. THE HELD-OUT      */
/*TEST-SET RATE IS IN THE DRAFT'S TABLE tab:transcription-performance.        */

clear all
set more off

if `"$REP_REPO"'=="" do "D:/repos/fixing_transcription_errors/replication/config.do"

local christian_torben "D:/SNU ECON Dropbox/sam hwang/fixing_transcription_errors/DATA/TRANSCRIPTIONS"
local root "`christian_torben'/USCensus1940FullCount/output_and_output1_ssha2025"

/*hi AND ak EXCLUDED, AS IN THE DISCORDANT SCRIPT.*/
local states "al ar az ca co ct dc de fl ga ia id il in ks ky la ma md me mi mn mo ms mt nc nd ne nh nj nm nv ny oh ok or pa ri sc sd tn tx ut va vt wa wi wv wy"

foreach v in conc full frst last nei one none one_ok f_ok l_ok {
	local T`v'=0
}
local nok=0

foreach s in `states' {

	capture use namefrst fs_namefrst namefrst_ml namelast fs_namelast namelast_ml_ditto using `"`root'/`s'/merged_data.dta"', clear
	if _rc {
		display as error "COULD NOT READ `s' (rc=" _rc ")"
		continue
	}
	local nok=`nok'+1

	/*CONCORDANT, HUMAN-COMPLETE*/
	generate byte conc = namefrst!="" & namelast!="" & fs_namefrst!="" & fs_namelast!="" & namefrst==fs_namefrst & namelast==fs_namelast
	quietly keep if conc

	/*MODEL RETURNED BOTH NAME FIELDS*/
	generate byte hasml = namefrst_ml!="" & namelast_ml_ditto!=""
	/*FIELD-LEVEL AGREEMENT; A BLANK MODEL FIELD NEVER COUNTS, BECAUSE THE */
	/*HUMAN FIELD IS NON-EMPTY HERE.                                        */
	generate byte f_ok = namefrst_ml==namefrst
	generate byte l_ok = namelast_ml_ditto==namelast

	quietly count
	local conc=r(N)
	quietly count if hasml & f_ok & l_ok
	local full=r(N)
	quietly count if hasml & f_ok & !l_ok
	local frst=r(N)
	quietly count if hasml & !f_ok & l_ok
	local last=r(N)
	quietly count if hasml & !f_ok & !l_ok
	local nei=r(N)
	/*EXACTLY ONE MODEL NAME FIELD PRESENT; AND OF THOSE, THE PRESENT ONE   */
	/*EQUALS THE HUMAN NAME.                                                */
	quietly count if !hasml & (namefrst_ml!="" | namelast_ml_ditto!="")
	local one=r(N)
	quietly count if !hasml & (f_ok | l_ok)
	local one_ok=r(N)
	/*NEITHER MODEL NAME FIELD PRESENT*/
	quietly count if namefrst_ml=="" & namelast_ml_ditto==""
	local none=r(N)
	/*FIELD-LEVEL, OVER ALL CONCORDANT RECORDS (MODEL OUTPUT NOT REQUIRED)*/
	quietly count if f_ok
	local f_ok=r(N)
	quietly count if l_ok
	local l_ok=r(N)

	if `full'+`frst'+`last'+`nei'+`one'+`none'!=`conc' {
		display as error "PARTITION FAILED in `s'"
		exit 459
	}

	foreach v in conc full frst last nei one none one_ok f_ok l_ok {
		local T`v'=`T`v''+``v''
	}
	display "DONE `s': concordant=`conc' full=`full' frst=`frst' last=`last' nei=`nei' one=`one' none=`none'"
}

local nexpected : word count `states'
if `nok'!=`nexpected' {
	display as error "INCOMPLETE RUN: `nok' of `nexpected' states contributed. No totals written."
	exit 459
}

display ""
display "================ `nok' STATES, CONCORDANT RECORDS ================"
display "concordant records            : `Tconc'"
display "model = human on both names   : `Tfull'  (" %5.2f 100*`Tfull'/`Tconc' "%)"
display "first name only               : `Tfrst'  (" %5.2f 100*`Tfrst'/`Tconc' "%)"
display "last name only                : `Tlast'  (" %5.2f 100*`Tlast'/`Tconc' "%)"
display "complete, neither name        : `Tnei'  (" %5.2f 100*`Tnei'/`Tconc' "%)"
display "model gave one name only      : `Tone'  (" %5.2f 100*`Tone'/`Tconc' "%)"
display "  ...and that name matches    : `Tone_ok'  (" %5.2f 100*`Tone_ok'/`Tconc' "%)"
display "model gave neither name       : `Tnone'  (" %5.2f 100*`Tnone'/`Tconc' "%)"
display "both names, given both output : " %5.2f 100*`Tfull'/(`Tconc'-`Tone'-`Tnone') "%"
display "first name agrees (all)       : " %5.2f 100*`Tf_ok'/`Tconc' "%"
display "last name agrees (all)        : " %5.2f 100*`Tl_ok'/`Tconc' "%"
display "==================================================================="

/*OPENED ONLY NOW, AFTER EVERY STATE HAS BEEN READ AND THE PARTITION HAS HELD, */
/*SO A FAILED RUN CANNOT TRUNCATE THE TRACKED RESULT FILE.                    */
repnum open using "$REP_RESULTS/compute_model_agreement_on_concordant.tex", script(CODE/compute_model_agreement_on_concordant.do)
repnum nConcordant              = `Tconc', format(%15.0fc)
repnum nConcordantMillions      = `Tconc'/1e6, format(%4.1f)
repnum concBothNames            = 100*`Tfull'/`Tconc', format(%4.1f)
repnum concFirstOnly            = 100*`Tfrst'/`Tconc', format(%4.1f)
repnum concLastOnly             = 100*`Tlast'/`Tconc', format(%4.1f)
repnum concNeitherName          = 100*`Tnei'/`Tconc', format(%4.1f)
repnum concOneNameOnly          = 100*`Tone'/`Tconc', format(%4.1f)
repnum concOneNameOnlyMatches   = 100*`Tone_ok'/`Tconc', format(%4.1f)
repnum concNoModelName          = 100*`Tnone'/`Tconc', format(%4.1f)
repnum concBothNamesGivenModel  = 100*`Tfull'/(`Tconc'-`Tone'-`Tnone'), format(%4.1f)
repnum concFirstAgree           = 100*`Tf_ok'/`Tconc', format(%4.1f)
repnum concLastAgree            = 100*`Tl_ok'/`Tconc', format(%4.1f)
repnum nStatesAgreementConc     = `nok', format(%3.0f)
repnum close
