local({
  # =========================================================================================
  # 1. Package Definition and Metadata
  # =========================================================================================
  require(rkwarddev)
  rkwarddev.required("0.08-1")

  plugin_name <- "rk.survey.wrangling"
  plugin_ver <- "0.2.0"

  package_about <- rk.XML.about(
    name = plugin_name,
    author = person(
      given = "Alfonso",
      family = "Cano",
      email = "alfonso.cano@correo.buap.mx",
      role = c("aut", "cre")
    ),
    about = list(
      desc = "A suite of plugins for manipulating complex survey objects using 'srvyr', 'survey', and 'stringr'. Includes batch transformations, recoding, composite scoring, and memory-safe factor-to-numeric parsing.",
      version = plugin_ver,
      date = format(Sys.Date(), "%Y-%m-%d"),
      url = "https://github.com/AlfCano/rk.survey.wrangling",
      license = "GPL (>= 3)"
    )
  )

  # =========================================================================================
  # 2. Helpers (XML Auto-Focus & JS Code Generation)
  # =========================================================================================
  make_svy_autofocus_logic <- function(obj_id, sel_id, extra_nodes = list()) {
    script_code <- paste0('
      gui.addChangeCommand("', obj_id, '.available", "update_root_', obj_id, '()");
      function update_root_', obj_id, '() {
        var obj = gui.getValue("', obj_id, '.available");
        if (obj !== "") {
          gui.setValue("', sel_id, '.root", obj + "$variables");
        } else {
          gui.setValue("', sel_id, '.root", "");
        }
      }
    ')
    do.call(rk.XML.logic, c(extra_nodes, list(XiMpLe::XMLNode("script", script_code))))
  }

  js_common_helper <- '
    function getCol(id) {
        var raw = getValue(id);
        if (!raw) return [];
        return raw.split("\\n").filter(function(n){ return n != "" }).map(function(item) {
            if (item.indexOf("[[") > -1) {
                var parts = item.split(\'[[\"\');
                var last = parts[parts.length - 1];
                return last.split(\'"]]\')[0];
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
        var first_var = raw_vars_string.split("\\n")[0];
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
        code += "## Restore variable labels\\n";
        code += "source_vars <- if(\'variables\' %in% names(" + source_obj + ")) " + source_obj + "$variables else " + source_obj + "\\n";
        code += "for(col_name in names(" + target_obj + ")) {\\n";
        code += "  try({\\n";
        code += "    if(col_name %in% names(source_vars)) {\\n";
        code += "      attr(" + target_obj + "[[col_name]], \'.rk.meta\') <- attr(source_vars[[col_name]], \'.rk.meta\')\\n";
        code += "    }\\n";
        code += "  }, silent=TRUE)\\n";
        code += "}\\n";
        return code;
    }
  '

  # =========================================================================================
  # 3. Component A: Survey Batch Transform
  # =========================================================================================
  svy_tr_selector <- rk.XML.varselector(id.name = "sel_svy_tr")
  svy_tr_obj <- rk.XML.varslot(label = "Survey design object", source = "sel_svy_tr", classes = c("survey.design", "svyrep.design"), required = TRUE, id.name = "obj_tr")
  svy_tr_vars <- rk.XML.varslot(label = "Variables to transform", source = "sel_svy_tr", multi = TRUE, required = TRUE, id.name = "vars_tr")
  svy_tr_group <- rk.XML.varslot(label = "Grouping variable(s) (Optional)", source = "sel_svy_tr", multi = TRUE, id.name = "vars_group_tr")

  svy_tr_func_drop <- rk.XML.dropdown(label = "Function", id.name = "func_tr", options = list(
      "Logarithm (log)" = list(val = "log", chk = TRUE),
      "Log10 (log10)" = list(val = "log10"),
      "Exponential (exp)" = list(val = "exp"),
      "Square Root (sqrt)" = list(val = "sqrt"),
      "Abs (abs)" = list(val = "abs"),
      "Standardize (scale)" = list(val = "scale"),
      "Mean (mean)" = list(val = "mean"),
      "Sum (sum)" = list(val = "sum"),
      "Standard Deviation (sd)" = list(val = "sd"),
      "Variance (var)" = list(val = "var"),
      "Minimum (min)" = list(val = "min"),
      "Maximum (max)" = list(val = "max"),
      "Convert to Numeric" = list(val = "as.numeric"),
      "Convert to Factor" = list(val = "as.factor"),
      "Custom..." = list(val = "custom")
  ))

  svy_tr_narm <- rk.XML.cbox(label = "Ignore NAs (na.rm = TRUE)", value = "1", chk = TRUE, id.name = "tr_narm_cbox")
  svy_tr_zeros_na <- rk.XML.cbox(label = "Treat Zeros as NA (e.g. for log)", value = "1", id.name = "tr_zeros_na_cbox")
  svy_tr_cust_input <- rk.XML.input(label = "Custom function (e.g., function(x) x^2)", id.name = "func_cust")

  svy_tr_naming <- rk.XML.input(label = "Naming pattern (glue syntax)", initial = "{.col}_{.fn}", id.name = "names_tr")
  svy_tr_help_label <- rk.XML.text("Use <b>{.col}</b> for original name and <b>{.fn}</b> for function name.<br>Leave empty to overwrite original variables.")

  svy_tr_save <- rk.XML.saveobj(label="Save to (overwrite or new object)", initial="design_tr", chk=TRUE, id.name="save_tr")
  svy_tr_preview <- rk.XML.preview(label="Preview data", id.name="preview_tr", mode="data")
  svy_tr_preview_note <- rk.XML.text("<i>Note: Preview limited to working columns (old & new) and 50 rows.</i>")

  svy_tr_dialog <- rk.XML.dialog(label = "Survey Batch Transform", child = rk.XML.tabbook(tabs = list(
      "Variable Selection" = rk.XML.row(
        rk.XML.col(svy_tr_selector),
        rk.XML.col(svy_tr_obj, svy_tr_vars, rk.XML.stretch(), rk.XML.frame(svy_tr_group, label = "Grouped Calculation"))
      ),
      "Transformation" = rk.XML.col(svy_tr_func_drop, svy_tr_narm, svy_tr_zeros_na, svy_tr_cust_input, rk.XML.stretch()),
      "Output Options" = rk.XML.col(svy_tr_naming, svy_tr_help_label, rk.XML.stretch(), svy_tr_preview, svy_tr_preview_note, svy_tr_save)
  )))

  conv_tr_cust <- rk.XML.convert(sources = list(string = svy_tr_func_drop), mode = c(equals = "custom"), id.name = "conv_tr_cust")
  svy_tr_logic <- make_svy_autofocus_logic("obj_tr", "sel_svy_tr", list(
    conv_tr_cust,
    rk.XML.connect(governor = conv_tr_cust, client = svy_tr_cust_input, set = "enabled")
  ))

  js_gen_svy_tr <- function(is_preview) {
    paste0(js_common_helper, '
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
      var name_arg = (naming == "") ? "" : ", .names = \\"" + naming + "\\"";
      var quoted_vars = vars.map(function(v) { return "\'" + v.replace(/\'/g, "\\\\\'") + "\'"; }).join(", ");

      ', if(is_preview) {
        '
      // PREVIEW MODE: Subset 50 rows & working columns BEFORE mutating (zero 15M RAM spike)
      var all_cols = groups.concat(vars).filter(function(v, i, a) { return a.indexOf(v) === i; });
      var quoted_all = all_cols.map(function(v) { return "\'" + v.replace(/\'/g, "\\\\\'") + "\'"; }).join(", ");

      echo("require(dplyr)\\n");
      echo("src_df <- if(\'variables\' %in% names(" + design_name + ")) " + design_name + "$variables else " + design_name + "\\n");
      echo("prev_df <- utils::head(src_df[, c(" + quoted_all + "), drop = FALSE], 50)\\n");
      if (naming === "") {
          echo("prev_orig <- prev_df[, c(" + quoted_vars + "), drop = FALSE]\\n");
          echo("names(prev_orig) <- paste0(names(prev_orig), \'_old\')\\n");
          echo("prev_new <- prev_df" + group_start + " %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), " + fn_call + "))" + group_end + "\\n");
          echo("preview_data <- as.data.frame(cbind(prev_orig, prev_new))\\n");
      } else {
          echo("preview_data <- as.data.frame(prev_df" + group_start + " %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), " + fn_call + name_arg + "))" + group_end + ")\\n");
      }
        '
      } else {
        '
      // MAIN MODE
      echo("require(srvyr)\\n");
      echo("require(dplyr)\\n");
      echo("design_tr <- " + design_name + " %>% srvyr::as_survey()" + svy_group_start + " %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), " + fn_call + name_arg + "))" + svy_group_end + "\\n");
      echo(genLabelRestoreCode(design_name, "design_tr"));
        '
      }
    )
  }

  js_print_svy_tr <- '
    if(getValue("save_tr.active")) {
      var save_name = getValue("save_tr").replace(/"/g, "\\\\\\"");
      echo("rk.header(\\"Survey Batch Transform: " + save_name + "\\", level=3, toc=FALSE)\\n");
    }
  '

  # =========================================================================================
  # 4. Component B: Survey Batch Recode
  # =========================================================================================
  svy_rc_selector <- rk.XML.varselector(id.name = "sel_svy_rc")
  svy_rc_obj <- rk.XML.varslot(label = "Survey design object", source = "sel_svy_rc", classes = c("survey.design", "svyrep.design"), required = TRUE, id.name = "obj_rc")
  svy_rc_vars <- rk.XML.varslot(label = "Variables to recode", source = "sel_svy_rc", multi = TRUE, required = TRUE, id.name = "vars_rc")

  svy_rc_matrix <- rk.XML.matrix(label = "Mapping Rules", id.name = "matrix_rules", columns = 2, min = 0, horiz_headers = c("Old Value", "New Value"), mode="string")
  svy_rc_in_type <- rk.XML.dropdown(label = "Input Data Type (Old Value)", id.name = "type_rc_in", options = list("Numeric / Integer" = list(val = "numeric", chk = TRUE), "Character / Factor" = list(val = "character")))
  svy_rc_else_radio <- rk.XML.radio(label = "Unmatched values (Else)", id.name = "rad_else_mode", options = list("Copy original values (Default)" = list(val = "copy", chk = TRUE), "Set to NA" = list(val = "na"), "Specific value..." = list(val = "specific")))
  svy_rc_else_custom <- rk.XML.input(label = "Value", id.name = "inp_else_custom", initial = "Other")

  svy_rc_out_type <- rk.XML.dropdown(label = "Output Data Type (New Value)", id.name = "type_rc_out", options = list("Numeric / Integer" = list(val = "numeric"), "Character / Factor" = list(val = "character", chk = TRUE)))
  svy_rc_suffix <- rk.XML.input(label = "Suffix", id.name = "suffix_rc", initial = "_rec")
  svy_rc_as_factor <- rk.XML.cbox(label = "Convert output to factor", id.name = "as_factor_rc", value = "1", chk=TRUE)

  svy_rc_save <- rk.XML.saveobj(label="Save result object", initial="design_rec", chk=TRUE, id.name="save_rc")
  svy_rc_preview <- rk.XML.preview(label="Preview data", id.name="preview_rc", mode="data")
  svy_rc_preview_note <- rk.XML.text("<i>Note: Preview limited to working columns (old & new) and 50 rows.</i>")

  svy_rc_dialog <- rk.XML.dialog(label = "Survey Batch Recode", child = rk.XML.tabbook(tabs = list(
      "Variable Selection" = rk.XML.row(rk.XML.col(svy_rc_selector), rk.XML.col(svy_rc_obj, svy_rc_vars, rk.XML.stretch())),
      "Recode Rules" = rk.XML.col(svy_rc_in_type, svy_rc_matrix, rk.XML.frame(svy_rc_else_radio, svy_rc_else_custom, label="Default Behavior")),
      "Output Options" = rk.XML.col(svy_rc_out_type, svy_rc_suffix, svy_rc_as_factor, rk.XML.stretch(), svy_rc_preview, svy_rc_preview_note, svy_rc_save)
  )))

  conv_rc_spec <- rk.XML.convert(sources = list(string = svy_rc_else_radio), mode = c(equals = "specific"), id.name = "conv_rc_spec")
  svy_rc_logic <- make_svy_autofocus_logic("obj_rc", "sel_svy_rc", list(
    conv_rc_spec,
    rk.XML.connect(governor = conv_rc_spec, client = svy_rc_else_custom, set = "enabled")
  ))

  js_gen_svy_rc <- function(is_preview) {
    paste0(js_common_helper, '
      var vars = getCol("vars_rc");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_rc");
      var design_name = getDesignName(raw_vars, "obj_rc");
      var raw_var_list = raw_vars.split("\\n").filter(function(n){ return n != "" });

      var in_type = getValue("type_rc_in");
      var out_type = getValue("type_rc_out");
      var suffix = getValue("suffix_rc");
      var as_fac = getValue("as_factor_rc");
      var else_mode = getValue("rad_else_mode");
      var else_custom = getValue("inp_else_custom");

      var olds = getList("matrix_rules.0");
      var news = getList("matrix_rules.1");
      var args = [];
      for (var i = 0; i < olds.length; i++) {
          var lhs = String(olds[i]).trim(); var rhs = String(news[i]).trim();
          if (lhs === "" || rhs === "") continue;

          var force_quote = lhs.indexOf(" ") > -1;
          if (in_type == "character" || force_quote) {
             if (lhs != "NA" && lhs.charAt(0) != \'"\' && lhs.charAt(0) != "\'") lhs = "\\"" + lhs + "\\"";
          }
          if (out_type == "character") {
             if (rhs == "NA") rhs = "NA_character_";
             else if (rhs.charAt(0) != \'"\' && rhs.charAt(0) != "\'") rhs = "\\"" + rhs + "\\"";
          } else {
             if (rhs == "NA") rhs = "NA_real_";
          }
          args.push(lhs + " ~ " + rhs);
      }

      if (else_mode == "copy") {
          if (out_type == "character") {
              args.push(".default = as.character(.)");
          } else {
              args.push(".default = as.numeric(as.character(.))");
          }
      } else if (else_mode == "na") {
          if (out_type == "character") args.push(".default = NA_character_");
          else args.push(".default = NA_real_");
      } else if (else_mode == "specific") {
          var def_val = else_custom;
          if (out_type == "character" && def_val != "NA" && def_val.charAt(0) != \'"\' && def_val.charAt(0) != "\'") {
              def_val = "\\"" + def_val + "\\"";
          } else if (out_type == "numeric" && def_val == "NA") {
              def_val = "NA_real_";
          }
          args.push(".default = " + def_val);
      }

      var match_args = args.join(", ");
      var name_arg = (suffix == "") ? "" : ", .names = \\"{.col}" + suffix + "\\"";
      // Fix: wrap factor input in as.character(.) for character mode so vctrs/case_match does not fail
      var lhs_target = (in_type == "character") ? "as.character(.)" : ".";
      var func_call = "dplyr::case_match(" + lhs_target + ", " + match_args + ")";
      if (as_fac == "1") { func_call = "as.factor(" + func_call + ")"; }

      var quoted_vars = vars.map(function(v) { return "\'" + v.replace(/\'/g, "\\\\\'") + "\'"; }).join(", ");

      ', if(is_preview) {
        '
      // PREVIEW MODE: Subset 50 rows & working columns BEFORE mutating
      echo("require(dplyr)\\n");
      echo("src_df <- if(\'variables\' %in% names(" + design_name + ")) " + design_name + "$variables else " + design_name + "\\n");
      echo("prev_df <- utils::head(src_df[, c(" + quoted_vars + "), drop = FALSE], 50)\\n");
      if (suffix === "") {
          echo("prev_orig <- prev_df\\n");
          echo("names(prev_orig) <- paste0(names(prev_orig), \'_old\')\\n");
          echo("prev_new <- prev_df %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), ~ " + func_call + "))\\n");
          echo("preview_data <- as.data.frame(cbind(prev_orig, prev_new))\\n");
      } else {
          echo("preview_data <- as.data.frame(prev_df %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), ~ " + func_call + name_arg + ")))\\n");
      }
        '
      } else {
        '
      // MAIN MODE
      echo("require(srvyr)\\n");
      echo("require(dplyr)\\n");
      echo("design_rec <- " + design_name + " %>% srvyr::as_survey() %>% dplyr::mutate(dplyr::across(c(" + quoted_vars + "), ~ " + func_call + name_arg + "))\\n");

      echo(genLabelRestoreCode(design_name, "design_rec"));

      echo("\\n# Copy variable labels to the new recoded variables\\n");
      for (var i = 0; i < vars.length; i++) {
          var old_v = vars[i];
          var new_v = old_v + suffix;
          var source_path = raw_var_list[i];
          echo("try(attr(design_rec[[\'" + new_v + "\']], \'.rk.meta\') <- attr(" + source_path + ", \'.rk.meta\'), silent=TRUE)\\n");
      }
        '
      }
    )
  }

  js_print_svy_rc <- '
    if(getValue("save_rc.active")) {
      var save_name = getValue("save_rc").replace(/"/g, "\\\\\\"");
      echo("rk.header(\\"Survey Batch Recode: " + save_name + "\\", level=3, toc=FALSE)\\n");
    }
  '

  # =========================================================================================
  # 5. Component C: Survey Composite Score
  # =========================================================================================
  svy_cp_selector <- rk.XML.varselector(id.name = "sel_svy_cp")
  svy_cp_obj <- rk.XML.varslot(label = "Survey design object", source = "sel_svy_cp", classes = c("survey.design", "svyrep.design"), required = TRUE, id.name = "obj_cp")
  svy_cp_vars <- rk.XML.varslot(label = "Items to aggregate", source = "sel_svy_cp", multi = TRUE, required = TRUE, id.name = "vars_cp")

  svy_cp_method <- rk.XML.dropdown(label = "Aggregation Method", id.name = "method_cp", options = list("Mean (Average)" = list(val = "rowMeans", chk = TRUE), "Sum (Total)" = list(val = "rowSums"), "Median" = list(val = "median"), "Minimum" = list(val = "pmin"), "Maximum" = list(val = "pmax"), "Standard Deviation (SD)" = list(val = "sd"), "Variance" = list(val = "var"), "Count (N valid)" = list(val = "count")))
  svy_cp_na <- rk.XML.cbox(label = "Remove NAs (na.rm = TRUE)", value = "1", chk = TRUE, id.name = "na_cp")
  svy_cp_newname <- rk.XML.input(label = "Name of new variable", initial = "new_score", required = TRUE, id.name = "name_cp")

  svy_cp_save <- rk.XML.saveobj(label="Save result as", initial="design_score", chk=TRUE, id.name="save_cp")
  svy_cp_preview <- rk.XML.preview(label="Preview data", id.name="preview_cp", mode="data")
  svy_cp_preview_note <- rk.XML.text("<i>Note: Preview limited to working columns (items & score) and 50 rows.</i>")

  svy_cp_dialog <- rk.XML.dialog(label = "Survey Composite Score", child = rk.XML.tabbook(tabs = list(
      "Variable Selection" = rk.XML.row(rk.XML.col(svy_cp_selector), rk.XML.col(svy_cp_obj, svy_cp_vars, rk.XML.stretch())),
      "Settings" = rk.XML.col(svy_cp_method, svy_cp_na, rk.XML.stretch()),
      "Output Options" = rk.XML.col(svy_cp_newname, rk.XML.stretch(), svy_cp_preview, svy_cp_preview_note, svy_cp_save)
  )))

  svy_cp_logic <- make_svy_autofocus_logic("obj_cp", "sel_svy_cp")

  js_gen_svy_cp <- function(is_preview) {
    paste0(js_common_helper, '
      var vars = getCol("vars_cp");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_cp");
      var design_name = getDesignName(raw_vars, "obj_cp");

      var method = getValue("method_cp");
      var newname = getValue("name_cp").trim();
      var use_na = getValue("na_cp") == "1";
      var na_arg = use_na ? "TRUE" : "FALSE";

      var quoted_vars = vars.map(function(v) { return "\'" + v.replace(/\'/g, "\\\\\'") + "\'"; }).join(", ");
      var vars_str = "dplyr::pick(c(" + quoted_vars + "))";
      var calc_code = "";

      if (method == "rowMeans") { calc_code = "rowMeans(" + vars_str + ", na.rm = " + na_arg + ")"; }
      else if (method == "rowSums") { calc_code = "rowSums(" + vars_str + ", na.rm = " + na_arg + ")"; }
      else if (method == "pmin") { calc_code = "do.call(pmin, c(" + vars_str + ", list(na.rm = " + na_arg + ")))"; }
      else if (method == "pmax") { calc_code = "do.call(pmax, c(" + vars_str + ", list(na.rm = " + na_arg + ")))"; }
      else if (method == "sd") { calc_code = "apply(" + vars_str + ", 1, sd, na.rm = " + na_arg + ")"; }
      else if (method == "median") { calc_code = "apply(" + vars_str + ", 1, median, na.rm = " + na_arg + ")"; }
      else if (method == "var") { calc_code = "apply(" + vars_str + ", 1, var, na.rm = " + na_arg + ")"; }
      else if (method == "count") { calc_code = "rowSums(!is.na(" + vars_str + "))"; }

      ', if(is_preview) {
        '
      // PREVIEW MODE: Subset 50 rows & working columns BEFORE calculating
      echo("require(dplyr)\\n");
      echo("src_df <- if(\'variables\' %in% names(" + design_name + ")) " + design_name + "$variables else " + design_name + "\\n");
      echo("prev_df <- utils::head(src_df[, c(" + quoted_vars + "), drop = FALSE], 50)\\n");
      echo("preview_data <- as.data.frame(prev_df %>% dplyr::mutate(`" + newname + "` = " + calc_code + "))\\n");
        '
      } else {
        '
      // MAIN MODE
      echo("require(srvyr)\\n");
      echo("require(dplyr)\\n");
      echo("design_score <- " + design_name + " %>% srvyr::as_survey() %>% dplyr::mutate(`" + newname + "` = " + calc_code + ")\\n");
      echo(genLabelRestoreCode(design_name, "design_score"));
        '
      }
    )
  }

  js_print_svy_cp <- '
    if(getValue("save_cp.active")) {
      var save_name = getValue("save_cp").replace(/"/g, "\\\\\\"");
      echo("rk.header(\\"Survey Composite Score Created: " + save_name + "\\", level=3, toc=FALSE)\\n");
    }
  '

  # =========================================================================================
  # 6. Component D (NEW): Survey Factor to Numeric (Memory-Safe via levels() + stringr)
  # =========================================================================================
  f2n_selector <- rk.XML.varselector(id.name = "sel_svy_f2n")
  f2n_obj  <- rk.XML.varslot(label = "Survey design object", source = "sel_svy_f2n", classes = c("survey.design", "svyrep.design"), required = TRUE, id.name = "obj_f2n")
  f2n_vars <- rk.XML.varslot(label = "Factor / Character variables to parse", source = "sel_svy_f2n", multi = TRUE, required = TRUE, id.name = "vars_f2n")

  f2n_mode <- rk.XML.dropdown(label = "Numeric Extraction Match", id.name = "mode_f2n", options = list(
    "First numeric match (e.g. '1910 (2000 PUMS)' -> 1910)" = list(val = "first", chk = TRUE),
    "Last numeric match (e.g. '1915-1924' -> 1924)"         = list(val = "last"),
    "Extract ALL numbers & join into text column"           = list(val = "all")
  ))
  f2n_use_delim  <- rk.XML.cbox(label = "Limit extraction until a stop delimiter", value = "1", chk = FALSE, id.name = "use_delim_f2n")
  f2n_delim_stop <- rk.XML.input(label = "Stop delimiter (e.g. '(' or type a space)", initial = "(", id.name = "delim_stop_f2n")
  f2n_delim_join <- rk.XML.input(label = "Join separator (for 'Extract ALL' mode)", initial = ",", id.name = "delim_join_f2n")

  f2n_clean_sep <- rk.XML.cbox(label = "Clean thousand commas & currency symbols (e.g. $175,000 -> 175000)", value = "1", chk = TRUE, id.name = "clean_sep_f2n")
  f2n_allow_neg <- rk.XML.cbox(label = "Allow negative signs (-)", value = "1", chk = TRUE, id.name = "allow_neg_f2n")
  f2n_zero_pat  <- rk.XML.input(label = "Regex pattern mapped to 0 (optional, leave empty to disable)", initial = "Less than 1|less than one year", id.name = "zero_pat_f2n")

  f2n_na_pat    <- rk.XML.input(label = "Regex pattern mapped to NA (optional, e.g. Missing|Refused|999)", id.name = "na_pat_f2n")

  f2n_out_type <- rk.XML.dropdown(label = "Output data type", id.name = "out_type_f2n", options = list(
    "Integer (as.integer - Half RAM)" = list(val = "integer", chk = TRUE),
    "Numeric / Double (as.numeric)"   = list(val = "numeric"),
    "Character (required for 'Extract ALL' joined output)" = list(val = "character")
  ))
  f2n_suffix       <- rk.XML.input(label = "Suffix (leave empty to overwrite original)", initial = "_num", id.name = "suffix_f2n")
  f2n_save         <- rk.XML.saveobj(label = "Save result object", initial = "design_num", chk = TRUE, id.name = "save_f2n")
  f2n_preview      <- rk.XML.preview(label = "Preview data", id.name = "preview_f2n", mode = "data")
  f2n_preview_note <- rk.XML.text("<i>Note: Preview limited to working columns (old & new) and 50 rows. Operates only on factor levels() to protect RAM.</i>")

  f2n_dialog <- rk.XML.dialog(label = "Survey Factor to Numeric", child = rk.XML.tabbook(tabs = list(
    "Variable Selection" = rk.XML.row(
      rk.XML.col(f2n_selector),
      rk.XML.col(f2n_obj, f2n_vars, rk.XML.stretch())
    ),
    "Parsing Rules" = rk.XML.col(
      f2n_mode,
      rk.XML.row(f2n_use_delim, f2n_delim_stop),
      f2n_delim_join,
      f2n_clean_sep,
      f2n_allow_neg,
      f2n_zero_pat,
      f2n_na_pat,
      rk.XML.stretch()
    ),
    "Output Options" = rk.XML.col(
      f2n_out_type, f2n_suffix, rk.XML.stretch(), f2n_preview, f2n_preview_note, f2n_save
    )
  )))

  conv_f2n_all <- rk.XML.convert(sources = list(string = f2n_mode), mode = c(equals = "all"), id.name = "conv_f2n_all")
  f2n_logic <- make_svy_autofocus_logic("obj_f2n", "sel_svy_f2n", list(
    conv_f2n_all,
    rk.XML.connect(governor = f2n_use_delim, get = "state", client = f2n_delim_stop, set = "enabled"),
    rk.XML.connect(governor = conv_f2n_all, client = f2n_delim_join, set = "enabled")
  ))

  js_gen_svy_f2n <- function(is_preview) {
    paste0(js_common_helper, '
      var vars = getCol("vars_f2n");
      if (vars.length === 0) return;
      var raw_vars = getValue("vars_f2n");
      var design_name = getDesignName(raw_vars, "obj_f2n");

      var mode = getValue("mode_f2n");
      var use_delim = getValue("use_delim_f2n") == "1";
      var delim_stop = getValue("delim_stop_f2n").replace(/\'/g, "\\\\\'");
      var delim_join = getValue("delim_join_f2n").replace(/\'/g, "\\\\\'");
      var clean_sep = getValue("clean_sep_f2n") == "1";
      var allow_neg = getValue("allow_neg_f2n") == "1";
      var zero_pat = getValue("zero_pat_f2n").trim().replace(/\'/g, "\\\\\'");
      var na_pat = getValue("na_pat_f2n").trim().replace(/\'/g, "\\\\\'");
      var out_type = getValue("out_type_f2n");
      var suffix = getValue("suffix_f2n").trim().replace(/\'/g, "\\\\\'");

      if (mode === "all") out_type = "character";

      var quoted_vars = vars.map(function(v) { return "\'" + v.replace(/\'/g, "\\\\\'") + "\'"; }).join(", ");

      echo("require(stringr)\\n");
      echo("parse_vec_levels <- function(lv) {\\n");
      echo("  lv_work <- lv\\n");
      if (use_delim && delim_stop !== "") {
        echo("  lv_work <- vapply(stringr::str_split(lv_work, stringr::fixed(\'" + delim_stop + "\'), n = 2L), `[`, character(1L), 1L)\\n");
      }
      if (clean_sep) {
        // Zero-backslash regex using character class [$]
        echo("  lv_work <- stringr::str_remove_all(lv_work, \'(?<=[0-9]),(?=[0-9])|[$]\')\\n");
      }
      var num_rx = allow_neg ? "-?[0-9]+([.][0-9]+)?" : "[0-9]+([.][0-9]+)?";
      if (mode === "first") {
        echo("  res <- stringr::str_extract(lv_work, \'" + num_rx + "\')\\n");
      } else if (mode === "last") {
        echo("  m_list <- stringr::str_extract_all(lv_work, \'" + num_rx + "\')\\n");
        echo("  res <- vapply(m_list, function(m) if (length(m) == 0L) NA_character_ else m[length(m)], character(1L))\\n");
      } else {
        echo("  m_list <- stringr::str_extract_all(lv_work, \'" + num_rx + "\')\\n");
        echo("  res <- vapply(m_list, function(m) if (length(m) == 0L) NA_character_ else paste(m, collapse = \'" + delim_join + "\'), character(1L))\\n");
      }
      if (zero_pat !== "") {
        echo("  z_idx <- stringr::str_detect(lv, stringr::regex(\'" + zero_pat + "\', ignore_case = TRUE))\\n");
        echo("  res[z_idx] <- \'0\'\\n");
      }
      if (na_pat !== "") {
        echo("  na_idx <- stringr::str_detect(lv, stringr::regex(\'" + na_pat + "\', ignore_case = TRUE))\\n");
        echo("  res[na_idx] <- NA_character_\\n");
      }
      if (out_type === "integer") {
        echo("  suppressWarnings(as.integer(as.numeric(res)))\\n");
      } else if (out_type === "numeric") {
        echo("  suppressWarnings(as.numeric(res))\\n");
      } else {
        echo("  as.character(res)\\n");
      }
      echo("}\\n\\n");

      echo("parse_col_safe <- function(x) {\\n");
      echo("  if (is.factor(x)) {\\n");
      echo("    mapa <- parse_vec_levels(levels(x))\\n");
      echo("    mapa[as.integer(x)]\\n");
      echo("  } else if (is.character(x)) {\\n");
      echo("    u_vals <- unique(x)\\n");
      echo("    mapa <- parse_vec_levels(u_vals)\\n");
      echo("    mapa[match(x, u_vals)]\\n");
      echo("  } else {\\n");
      if (out_type === "integer") echo("    as.integer(x)\\n");
      else if (out_type === "numeric") echo("    as.numeric(x)\\n");
      else echo("    as.character(x)\\n");
      echo("  }\\n");
      echo("}\\n\\n");

      ', if(is_preview) {
        '
      // PREVIEW MODE: Only first 50 rows & working columns (old & new)
      echo("src_df <- if(\'variables\' %in% names(" + design_name + ")) " + design_name + "$variables else " + design_name + "\\n");
      echo("prev_in <- utils::head(src_df[, c(" + quoted_vars + "), drop = FALSE], 50)\\n");
      echo("prev_list <- list()\\n");
      echo("for (v in c(" + quoted_vars + ")) {\\n");
      if (suffix === "") {
        echo("  prev_list[[paste0(v, \'_old\')]] <- prev_in[[v]]\\n");
        echo("  prev_list[[v]] <- parse_col_safe(prev_in[[v]])\\n");
      } else {
        echo("  prev_list[[v]] <- prev_in[[v]]\\n");
        echo("  prev_list[[paste0(v, \'" + suffix + "\')]] <- parse_col_safe(prev_in[[v]])\\n");
      }
      echo("}\\n");
      echo("preview_data <- as.data.frame(prev_list, stringsAsFactors = FALSE)\\n");
        '
      } else {
        '
      // MAIN MODE: Direct column-level update without duplicating survey.design via srvyr
      echo("design_num <- " + design_name + "\\n");
      echo("is_svy <- \'variables\' %in% names(design_num)\\n");
      echo("for (v in c(" + quoted_vars + ")) {\\n");
      echo("  new_v <- paste0(v, \'" + suffix + "\')\\n");
      echo("  if (is_svy) {\\n");
      echo("    old_meta <- attr(design_num$variables[[v]], \'.rk.meta\')\\n");
      echo("    design_num$variables[[new_v]] <- parse_col_safe(design_num$variables[[v]])\\n");
      echo("    if (!is.null(old_meta)) attr(design_num$variables[[new_v]], \'.rk.meta\') <- old_meta\\n");
      echo("  } else {\\n");
      echo("    old_meta <- attr(design_num[[v]], \'.rk.meta\')\\n");
      echo("    design_num[[new_v]] <- parse_col_safe(design_num[[v]])\\n");
      echo("    if (!is.null(old_meta)) attr(design_num[[new_v]], \'.rk.meta\') <- old_meta\\n");
      echo("  }\\n");
      echo("}\\n");
        '
      }
    )
  }

  js_print_svy_f2n <- '
    if(getValue("save_f2n.active")) {
      var save_name = getValue("save_f2n").replace(/"/g, "\\\\\\"");
      echo("rk.header(\\"Survey Factor to Numeric: " + save_name + "\\", level=3, toc=FALSE)\\n");
    }
  '

  # =========================================================================================
  # 7. Final Skeleton Generation
  # =========================================================================================
  comp_svy_recode <- rk.plugin.component(
    "Survey Batch Recode",
    xml = list(dialog = svy_rc_dialog, logic = svy_rc_logic),
    js = list(require = c("srvyr", "dplyr", "survey"), calculate = js_gen_svy_rc(FALSE), preview = js_gen_svy_rc(TRUE), printout = js_print_svy_rc),
    hierarchy = list("Survey", "Survey Wrangling"),
    rkh = list(summary = rk.rkh.summary("Recode multiple variables within a survey design object using srvyr."))
  )

  comp_svy_composite <- rk.plugin.component(
    "Survey Composite Score",
    xml = list(dialog = svy_cp_dialog, logic = svy_cp_logic),
    js = list(require = c("srvyr", "dplyr", "survey"), calculate = js_gen_svy_cp(FALSE), preview = js_gen_svy_cp(TRUE), printout = js_print_svy_cp),
    hierarchy = list("Survey", "Survey Wrangling"),
    rkh = list(summary = rk.rkh.summary("Calculate row-wise scores (Mean/Sum) within a survey design object."))
  )

  comp_svy_f2n <- rk.plugin.component(
    "Survey Factor to Numeric",
    xml = list(dialog = f2n_dialog, logic = f2n_logic),
    js = list(require = c("stringr", "survey"), calculate = js_gen_svy_f2n(FALSE), preview = js_gen_svy_f2n(TRUE), printout = js_print_svy_f2n),
    hierarchy = list("Survey", "Survey Wrangling"),
    rkh = list(summary = rk.rkh.summary("Extract numeric values from factor levels in bulk using stringr without high RAM overhead."))
  )

  unlink(plugin_name, recursive = TRUE)

  rk.plugin.skeleton(
    about = package_about,
    path = ".",
    xml = list(dialog = svy_tr_dialog, logic = svy_tr_logic),
    js = list(calculate = js_gen_svy_tr(FALSE), preview = js_gen_svy_tr(TRUE), printout = js_print_svy_tr),
    rkh = list(summary = rk.rkh.summary("Apply a function to multiple variables within a survey design object using srvyr.")),
    pluginmap = list(name = "Survey Batch Transform", hierarchy = list("Survey", "Survey Wrangling"), po_id = "rk_survey_wrangling"),
    components = list(comp_svy_recode, comp_svy_composite, comp_svy_f2n),
    create = c("pmap", "xml", "js", "desc", "rkh"),
    load = TRUE, overwrite = TRUE, show = FALSE
  )

  cat("\nPlugin 'rk.survey.wrangling' (v0.2.0) generated successfully.\n")
})
