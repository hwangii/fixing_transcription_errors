*! repnumget 1.0  2026-12-16  read back one number written by repnum
*! Part of the replication package -- see replication/README.md.
*!
*!   repnumget <Key> using "<file>.tex"
*!
*! Returns r(raw), the unrounded value repnum wrote for \Key in that file.
*! Used by scripts that must reproduce another script's numbers (the FS
*! tables check their Ancestry and Ours columns against the main table this
*! way), so the check follows the main table instead of a hardcoded copy.
*! A key that is missing, repeated, or has no numeric raw= is an error.

program define repnumget, rclass
	version 15.1
	syntax name(name=key) using/
	confirm file `"`using'"'
	tempname h
	local hits 0
	local raw ""
	file open `h' using `"`using'"', read text
	file read `h' line
	while r(eof) == 0 {
		if strpos(`"`macval(line)'"', "\newcommand{\\`key'}{") == 1 {
			local ++hits
			if ustrregexm(`"`macval(line)'"', "% raw=([-+0-9.eE]+)\s*$") local raw = ustrregexs(1)
		}
		file read `h' line
	}
	file close `h'
	if `hits' != 1 {
		display as error `"repnumget: \\`key' found `hits' times in `using' (need exactly 1)"'
		exit 9
	}
	if `"`raw'"' == "" | missing(real(`"`raw'"')) {
		display as error `"repnumget: \\`key' in `using' has no numeric raw= value"'
		exit 9
	}
	return scalar raw = real(`"`raw'"')
end
