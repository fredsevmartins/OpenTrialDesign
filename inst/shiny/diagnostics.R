# The R API and stored conditions remain in English. Only format the message
# when displaying it, so changing the session language also updates old errors.
diagnostic_templates <- grep("%s", names(translation_catalog), fixed = TRUE, value = TRUE)
diagnostic_patterns <- paste0("\\A\\Q",
  gsub("%s", "\\E(.+?)\\Q", diagnostic_templates, fixed = TRUE), "\\E\\z")

localized_diagnostic <- function(message, language) {
  if (!language %in% c("pt-BR", "es") || !length(message) || is.na(message)) return(message)
  if (message %in% names(translation_catalog)) return(translated(message, language))

  # Only known complete sentences are templates. Substitutions are always
  # data, never format strings. Keep API identifiers, choices and numbers.
  for (i in seq_along(diagnostic_patterns)) {
    fields <- regmatches(message, regexec(diagnostic_patterns[i], message, perl = TRUE))[[1]]
    if (!length(fields)) next
    args <- fields[-1]
    if (grepl(" ", args[1], fixed = TRUE) &&
        !startsWith(diagnostic_templates[i], "unknown project parameters: ")) {
      args[1] <- translated(args[1], language)
    }
    format <- translated(diagnostic_templates[i], language)
    return(do.call(sprintf, c(list(format), as.list(args))))
  }
  message
}
