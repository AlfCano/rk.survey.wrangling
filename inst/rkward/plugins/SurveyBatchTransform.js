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
  
      var vars = getCol("vars_tr");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_tr");
      var design_name = getDesignName(raw_vars, "obj_tr");

      var func = getValue("func_tr");
      var func_cust = getValue("func_cust");
      var use_na_rm = getValue("tr_narm_cbox") == "1";
      var use_zeros_na = getValue("tr_zeros_na_cbox") == "1";
      var naming = getValue("names_tr");
      var groups = getCol("vars_group_tr");

      var group_start = "";
      var group_end = "";
      if (groups.length > 0) {
          var q_groups = groups.map(function(g) { return "`" + g + "`"; }).join(", ");
          group_start = " %>% dplyr::group_by(" + q_groups + ")";
          group_end = " %>% dplyr::ungroup()";
      }

      var svy_group_start = "";
      var svy_group_end = "";
      if (groups.length > 0) {
          var q_svy_g = groups.map(function(g) { return "`" + g + "`"; }).join(", ");
          svy_group_start = " %>% srvyr::group_by(" + q_svy_g + ")";
          svy_group_end = " %>% srvyr::ungroup()";
      }

      var input_ptr = use_zeros_na ? "dplyr::na_if(., 0)" : ".";
      var fn_call = "";
      if (func == "custom") {
          fn_call = func_cust;
      } else {
          var is_summary = ["mean","sum","sd","var","min","max"].indexOf(func) > -1;
          if (use_zeros_na || (use_na_rm && is_summary)) {
             var params = input_ptr;
             if (use_na_rm && is_summary) params += ", na.rm = TRUE";
             fn_call = "list(" + func + " = ~ " + func + "(" + params + "))";
          } else {
             fn_call = func;
          }
      }
      var name_arg = (naming == "") ? "" : ", .names = \"" + naming + "\"";
      var quoted_vars = vars.map(function(v) { return "'" + v.replace(/'/g, "\\'") + "'"; }).join(", ");

      
      // PREVIEW MODE: Subset 50 rows & working columns BEFORE mutating (zero 15M RAM spike)
      var all_cols = groups.concat(vars).filter(function(v, i, a) { return a.indexOf(v) === i; });
      var quoted_all = all_cols.map(function(v) { return "'" + v.replace(/'/g, "\\'") + "'"; }).join(", ");

      echo("require(dplyr)\n");
      echo("src_df <- if('variables' %in% names(" + design_name + ")) " + design_name + "$variables else " + design_name + "\n");
      echo("prev_df <- utils::head(src_df[, c(" + quoted_all + "), drop = FALSE], 50)\n");
      if (naming === "") {
          echo("prev_orig <- prev_df[, c(" + quoted_vars + "), drop = FALSE]\n");
          echo("names(prev_orig) <- paste0(names(prev_orig), '_old')\n");
          echo("prev_new <- prev_df" + group_start + " %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), " + fn_call + "))" + group_end + "\n");
          echo("preview_data <- as.data.frame(cbind(prev_orig, prev_new))\n");
      } else {
          echo("preview_data <- as.data.frame(prev_df" + group_start + " %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), " + fn_call + name_arg + "))" + group_end + ")\n");
      }
        
}

function preprocess(is_preview){
	// add requirements etc. here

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
  
      var vars = getCol("vars_tr");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_tr");
      var design_name = getDesignName(raw_vars, "obj_tr");

      var func = getValue("func_tr");
      var func_cust = getValue("func_cust");
      var use_na_rm = getValue("tr_narm_cbox") == "1";
      var use_zeros_na = getValue("tr_zeros_na_cbox") == "1";
      var naming = getValue("names_tr");
      var groups = getCol("vars_group_tr");

      var group_start = "";
      var group_end = "";
      if (groups.length > 0) {
          var q_groups = groups.map(function(g) { return "`" + g + "`"; }).join(", ");
          group_start = " %>% dplyr::group_by(" + q_groups + ")";
          group_end = " %>% dplyr::ungroup()";
      }

      var svy_group_start = "";
      var svy_group_end = "";
      if (groups.length > 0) {
          var q_svy_g = groups.map(function(g) { return "`" + g + "`"; }).join(", ");
          svy_group_start = " %>% srvyr::group_by(" + q_svy_g + ")";
          svy_group_end = " %>% srvyr::ungroup()";
      }

      var input_ptr = use_zeros_na ? "dplyr::na_if(., 0)" : ".";
      var fn_call = "";
      if (func == "custom") {
          fn_call = func_cust;
      } else {
          var is_summary = ["mean","sum","sd","var","min","max"].indexOf(func) > -1;
          if (use_zeros_na || (use_na_rm && is_summary)) {
             var params = input_ptr;
             if (use_na_rm && is_summary) params += ", na.rm = TRUE";
             fn_call = "list(" + func + " = ~ " + func + "(" + params + "))";
          } else {
             fn_call = func;
          }
      }
      var name_arg = (naming == "") ? "" : ", .names = \"" + naming + "\"";
      var quoted_vars = vars.map(function(v) { return "'" + v.replace(/'/g, "\\'") + "'"; }).join(", ");

      
      // MAIN MODE
      echo("require(srvyr)\n");
      echo("require(dplyr)\n");
      echo("design_tr <- " + design_name + " %>% srvyr::as_survey()" + svy_group_start + " %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), " + fn_call + name_arg + "))" + svy_group_end + "\n");
      echo(genLabelRestoreCode(design_name, "design_tr"));
        
}

function printout(is_preview){
	// read in variables from dialog


	// printout the results
	if(!is_preview) {
		new Header(i18n("Survey Batch Transform results")).print();	
	}
    if(getValue("save_tr.active")) {
      var save_name = getValue("save_tr").replace(/"/g, "\\\"");
      echo("rk.header(\"Survey Batch Transform: " + save_name + "\", level=3, toc=FALSE)\n");
    }
  
	if(!is_preview) {
		//// save result object
		// read in saveobject variables
		var saveTr = getValue("save_tr");
		var saveTrActive = getValue("save_tr.active");
		var saveTrParent = getValue("save_tr.parent");
		// assign object to chosen environment
		if(saveTrActive) {
			echo(".GlobalEnv$" + saveTr + " <- design_tr\n");
		}	
	}

}

