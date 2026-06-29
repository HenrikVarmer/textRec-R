# Optional, archived dependencies -------------------------------------------
#
# `textmineR` and `ldatuning` were both removed from CRAN. They remain the
# engines behind constructDTM() and automate_topics, but they are resolved at
# run time from the user's library rather than declared as package
# dependencies. Using a string-based lookup (find.package() + getExportedValue())
# instead of `pkg::fun` keeps these archived packages out of textRec's declared
# dependency graph -- so the package installs and `R CMD check`s with only its
# actively-maintained CRAN dependencies -- while still giving callers a clear,
# actionable error when they invoke a path that needs a package they have not
# installed.

#' Resolve an exported function from an optional, non-CRAN package
#'
#' @param pkg Package name.
#' @param fun Exported function name.
#' @param install_hint A short string telling the user how to install \code{pkg}.
#' @return The requested function.
#' @keywords internal
#' @noRd
optional_fun <- function(pkg, fun, install_hint) {
  if (length(find.package(pkg, quiet = TRUE)) == 0L) {
    stop(
      sprintf(
        "Package '%s' is required for this functionality but is not installed.\n%s",
        pkg, install_hint
      ),
      call. = FALSE
    )
  }
  getExportedValue(pkg, fun)
}
