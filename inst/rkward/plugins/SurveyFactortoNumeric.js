// this code was generated using the rkwarddev package.
// perhaps don't make changes here, but in the rkwarddev script instead!

function preview(){
	
    function getCol(id) {
        var raw = getValue(id);
        if (!raw) return [];
        return raw.split("\n").filter(function(n){ return n != "" }).map(function(item) {
            if (item.indexOf("[[") > -1) {
                var parts = item.split('[["');
                var last = parts[parts.length - 1];
                return last.split('"]]')[0];
            } else if (item.indexOf("$") > -1) {
                return item.substring(item.lastIndexOf("$") + 1);
            }
            return item;
        });
    }

    function getDesignName(raw_vars_string, obj_slot_id) {
        if (obj_slot_id) {
            var obj_val = getValue(obj_slot_id);
            if (obj_val && obj_val !== "") return obj_val;
        }
        if (!raw_vars_string) return "";
        var first_var = raw_vars_string.split("\n")[0];
        if (first_var.indexOf("$variables") > -1) {
            return first_var.split("$variables")[0];
        } else if (first_var.indexOf("[[") > -1) {
            return first_var.substring(0, first_var.indexOf("[["));
        } else if (first_var.indexOf("$") > -1) {
            return first_var.split("$")[0];
        }
        return first_var;
    }

    function genLabelRestoreCode(source_obj, target_obj) {
        var code = "";
        code += "## Restore variable labels\n";
        code += "source_vars <- if('variables' %in% names(" + source_obj + ")) " + source_obj + "$variables else " + source_obj + "\n";
        code += "for(col_name in names(" + target_obj + ")) {\n";
        code += "  try({\n";
        code += "    if(col_name %in% names(source_vars)) {\n";
        code += "      attr(" + target_obj + "[[col_name]], '.rk.meta') <- attr(source_vars[[col_name]], '.rk.meta')\n";
        code += "    }\n";
        code += "  }, silent=TRUE)\n";
        code += "}\n";
        return code;
    }
  
      var vars = getCol("vars_f2n");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_f2n");
      var design_name = getDesignName(raw_vars, "obj_f2n");

      var mode = getValue("mode_f2n");
      var use_delim = getValue("use_delim_f2n") == "1";
      var delim_stop = getValue("delim_stop_f2n").replace(/'/g, "\\'");
      var delim_join = getValue("delim_join_f2n").replace(/'/g, "\\'");
      var clean_sep = getValue("clean_sep_f2n") == "1";
      var allow_neg = getValue("allow_neg_f2n") == "1";
      var zero_pat = getValue("zero_pat_f2n").trim().replace(/'/g, "\\'");
      var na_pat = getValue("na_pat_f2n").trim().replace(/'/g, "\\'");
      var out_type = getValue("out_type_f2n");
      var suffix = getValue("suffix_f2n").trim().replace(/'/g, "\\'");

      if (mode === "all") out_type = "character";

      var quoted_vars = vars.map(function(v) { return "'" + v.replace(/'/g, "\\'") + "'"; }).join(", ");

      echo("require(stringr)\n");
      echo("parse_vec_levels <- function(lv) {\n");
      echo("  lv_work <- lv\n");
      if (use_delim && delim_stop !== "") {
        echo("  lv_work <- vapply(stringr::str_split(lv_work, stringr::fixed('" + delim_stop + "'), n = 2L), `[`, character(1L), 1L)\n");
      }
      if (clean_sep) {
        // Zero-backslash regex using character class [$]
        echo("  lv_work <- stringr::str_remove_all(lv_work, '(?<=[0-9]),(?=[0-9])|[$]')\n");
      }
      var num_rx = allow_neg ? "-?[0-9]+([.][0-9]+)?" : "[0-9]+([.][0-9]+)?";
      if (mode === "first") {
        echo("  res <- stringr::str_extract(lv_work, '" + num_rx + "')\n");
      } else if (mode === "last") {
        echo("  m_list <- stringr::str_extract_all(lv_work, '" + num_rx + "')\n");
        echo("  res <- vapply(m_list, function(m) if (length(m) == 0L) NA_character_ else m[length(m)], character(1L))\n");
      } else {
        echo("  m_list <- stringr::str_extract_all(lv_work, '" + num_rx + "')\n");
        echo("  res <- vapply(m_list, function(m) if (length(m) == 0L) NA_character_ else paste(m, collapse = '" + delim_join + "'), character(1L))\n");
      }
      if (zero_pat !== "") {
        echo("  z_idx <- stringr::str_detect(lv, stringr::regex('" + zero_pat + "', ignore_case = TRUE))\n");
        echo("  res[z_idx] <- '0'\n");
      }
      if (na_pat !== "") {
        echo("  na_idx <- stringr::str_detect(lv, stringr::regex('" + na_pat + "', ignore_case = TRUE))\n");
        echo("  res[na_idx] <- NA_character_\n");
      }
      if (out_type === "integer") {
        echo("  suppressWarnings(as.integer(as.numeric(res)))\n");
      } else if (out_type === "numeric") {
        echo("  suppressWarnings(as.numeric(res))\n");
      } else {
        echo("  as.character(res)\n");
      }
      echo("}\n\n");

      echo("parse_col_safe <- function(x) {\n");
      echo("  if (is.factor(x)) {\n");
      echo("    mapa <- parse_vec_levels(levels(x))\n");
      echo("    mapa[as.integer(x)]\n");
      echo("  } else if (is.character(x)) {\n");
      echo("    u_vals <- unique(x)\n");
      echo("    mapa <- parse_vec_levels(u_vals)\n");
      echo("    mapa[match(x, u_vals)]\n");
      echo("  } else {\n");
      if (out_type === "integer") echo("    as.integer(x)\n");
      else if (out_type === "numeric") echo("    as.numeric(x)\n");
      else echo("    as.character(x)\n");
      echo("  }\n");
      echo("}\n\n");

      
      // PREVIEW MODE: Only first 50 rows & working columns (old & new)
      echo("src_df <- if('variables' %in% names(" + design_name + ")) " + design_name + "$variables else " + design_name + "\n");
      echo("prev_in <- utils::head(src_df[, c(" + quoted_vars + "), drop = FALSE], 50)\n");
      echo("prev_list <- list()\n");
      echo("for (v in c(" + quoted_vars + ")) {\n");
      if (suffix === "") {
        echo("  prev_list[[paste0(v, '_old')]] <- prev_in[[v]]\n");
        echo("  prev_list[[v]] <- parse_col_safe(prev_in[[v]])\n");
      } else {
        echo("  prev_list[[v]] <- prev_in[[v]]\n");
        echo("  prev_list[[paste0(v, '" + suffix + "')]] <- parse_col_safe(prev_in[[v]])\n");
      }
      echo("}\n");
      echo("preview_data <- as.data.frame(prev_list, stringsAsFactors = FALSE)\n");
        
}

function preprocess(is_preview){
	// add requirements etc. here
	if(is_preview) {
		echo("if(!base::require(stringr)){stop(" + i18n("Preview not available, because package stringr is not installed or cannot be loaded.") + ")}\n");
	} else {
		echo("require(stringr)\n");
	}	if(is_preview) {
		echo("if(!base::require(survey)){stop(" + i18n("Preview not available, because package survey is not installed or cannot be loaded.") + ")}\n");
	} else {
		echo("require(survey)\n");
	}
}

function calculate(is_preview){
	// read in variables from dialog


	// the R code to be evaluated

    function getCol(id) {
        var raw = getValue(id);
        if (!raw) return [];
        return raw.split("\n").filter(function(n){ return n != "" }).map(function(item) {
            if (item.indexOf("[[") > -1) {
                var parts = item.split('[["');
                var last = parts[parts.length - 1];
                return last.split('"]]')[0];
            } else if (item.indexOf("$") > -1) {
                return item.substring(item.lastIndexOf("$") + 1);
            }
            return item;
        });
    }

    function getDesignName(raw_vars_string, obj_slot_id) {
        if (obj_slot_id) {
            var obj_val = getValue(obj_slot_id);
            if (obj_val && obj_val !== "") return obj_val;
        }
        if (!raw_vars_string) return "";
        var first_var = raw_vars_string.split("\n")[0];
        if (first_var.indexOf("$variables") > -1) {
            return first_var.split("$variables")[0];
        } else if (first_var.indexOf("[[") > -1) {
            return first_var.substring(0, first_var.indexOf("[["));
        } else if (first_var.indexOf("$") > -1) {
            return first_var.split("$")[0];
        }
        return first_var;
    }

    function genLabelRestoreCode(source_obj, target_obj) {
        var code = "";
        code += "## Restore variable labels\n";
        code += "source_vars <- if('variables' %in% names(" + source_obj + ")) " + source_obj + "$variables else " + source_obj + "\n";
        code += "for(col_name in names(" + target_obj + ")) {\n";
        code += "  try({\n";
        code += "    if(col_name %in% names(source_vars)) {\n";
        code += "      attr(" + target_obj + "[[col_name]], '.rk.meta') <- attr(source_vars[[col_name]], '.rk.meta')\n";
        code += "    }\n";
        code += "  }, silent=TRUE)\n";
        code += "}\n";
        return code;
    }
  
      var vars = getCol("vars_f2n");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_f2n");
      var design_name = getDesignName(raw_vars, "obj_f2n");

      var mode = getValue("mode_f2n");
      var use_delim = getValue("use_delim_f2n") == "1";
      var delim_stop = getValue("delim_stop_f2n").replace(/'/g, "\\'");
      var delim_join = getValue("delim_join_f2n").replace(/'/g, "\\'");
      var clean_sep = getValue("clean_sep_f2n") == "1";
      var allow_neg = getValue("allow_neg_f2n") == "1";
      var zero_pat = getValue("zero_pat_f2n").trim().replace(/'/g, "\\'");
      var na_pat = getValue("na_pat_f2n").trim().replace(/'/g, "\\'");
      var out_type = getValue("out_type_f2n");
      var suffix = getValue("suffix_f2n").trim().replace(/'/g, "\\'");

      if (mode === "all") out_type = "character";

      var quoted_vars = vars.map(function(v) { return "'" + v.replace(/'/g, "\\'") + "'"; }).join(", ");

      echo("require(stringr)\n");
      echo("parse_vec_levels <- function(lv) {\n");
      echo("  lv_work <- lv\n");
      if (use_delim && delim_stop !== "") {
        echo("  lv_work <- vapply(stringr::str_split(lv_work, stringr::fixed('" + delim_stop + "'), n = 2L), `[`, character(1L), 1L)\n");
      }
      if (clean_sep) {
        // Zero-backslash regex using character class [$]
        echo("  lv_work <- stringr::str_remove_all(lv_work, '(?<=[0-9]),(?=[0-9])|[$]')\n");
      }
      var num_rx = allow_neg ? "-?[0-9]+([.][0-9]+)?" : "[0-9]+([.][0-9]+)?";
      if (mode === "first") {
        echo("  res <- stringr::str_extract(lv_work, '" + num_rx + "')\n");
      } else if (mode === "last") {
        echo("  m_list <- stringr::str_extract_all(lv_work, '" + num_rx + "')\n");
        echo("  res <- vapply(m_list, function(m) if (length(m) == 0L) NA_character_ else m[length(m)], character(1L))\n");
      } else {
        echo("  m_list <- stringr::str_extract_all(lv_work, '" + num_rx + "')\n");
        echo("  res <- vapply(m_list, function(m) if (length(m) == 0L) NA_character_ else paste(m, collapse = '" + delim_join + "'), character(1L))\n");
      }
      if (zero_pat !== "") {
        echo("  z_idx <- stringr::str_detect(lv, stringr::regex('" + zero_pat + "', ignore_case = TRUE))\n");
        echo("  res[z_idx] <- '0'\n");
      }
      if (na_pat !== "") {
        echo("  na_idx <- stringr::str_detect(lv, stringr::regex('" + na_pat + "', ignore_case = TRUE))\n");
        echo("  res[na_idx] <- NA_character_\n");
      }
      if (out_type === "integer") {
        echo("  suppressWarnings(as.integer(as.numeric(res)))\n");
      } else if (out_type === "numeric") {
        echo("  suppressWarnings(as.numeric(res))\n");
      } else {
        echo("  as.character(res)\n");
      }
      echo("}\n\n");

      echo("parse_col_safe <- function(x) {\n");
      echo("  if (is.factor(x)) {\n");
      echo("    mapa <- parse_vec_levels(levels(x))\n");
      echo("    mapa[as.integer(x)]\n");
      echo("  } else if (is.character(x)) {\n");
      echo("    u_vals <- unique(x)\n");
      echo("    mapa <- parse_vec_levels(u_vals)\n");
      echo("    mapa[match(x, u_vals)]\n");
      echo("  } else {\n");
      if (out_type === "integer") echo("    as.integer(x)\n");
      else if (out_type === "numeric") echo("    as.numeric(x)\n");
      else echo("    as.character(x)\n");
      echo("  }\n");
      echo("}\n\n");

      
      // MAIN MODE: Direct column-level update without duplicating survey.design via srvyr
      echo("design_num <- " + design_name + "\n");
      echo("is_svy <- 'variables' %in% names(design_num)\n");
      echo("for (v in c(" + quoted_vars + ")) {\n");
      echo("  new_v <- paste0(v, '" + suffix + "')\n");
      echo("  if (is_svy) {\n");
      echo("    old_meta <- attr(design_num$variables[[v]], '.rk.meta')\n");
      echo("    design_num$variables[[new_v]] <- parse_col_safe(design_num$variables[[v]])\n");
      echo("    if (!is.null(old_meta)) attr(design_num$variables[[new_v]], '.rk.meta') <- old_meta\n");
      echo("  } else {\n");
      echo("    old_meta <- attr(design_num[[v]], '.rk.meta')\n");
      echo("    design_num[[new_v]] <- parse_col_safe(design_num[[v]])\n");
      echo("    if (!is.null(old_meta)) attr(design_num[[new_v]], '.rk.meta') <- old_meta\n");
      echo("  }\n");
      echo("}\n");
        
}

function printout(is_preview){
	// read in variables from dialog


	// printout the results
	if(!is_preview) {
		new Header(i18n("Survey Factor to Numeric results")).print();	
	}
    if(getValue("save_f2n.active")) {
      var save_name = getValue("save_f2n").replace(/"/g, "\\\"");
      echo("rk.header(\"Survey Factor to Numeric: " + save_name + "\", level=3, toc=FALSE)\n");
    }
  
	if(!is_preview) {
		//// save result object
		// read in saveobject variables
		var saveF2n = getValue("save_f2n");
		var saveF2nActive = getValue("save_f2n.active");
		var saveF2nParent = getValue("save_f2n.parent");
		// assign object to chosen environment
		if(saveF2nActive) {
			echo(".GlobalEnv$" + saveF2n + " <- design_num\n");
		}	
	}

}

