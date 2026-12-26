# Adds the paper's driver to the app's own build without changing the app (see paper/README.md).
# EVAL so that the path is filled in now: a deferred call would read it after this file is done.
cmake_language(EVAL CODE "cmake_language(DEFER CALL nozzle_app designs [[${CMAKE_CURRENT_LIST_DIR}/designs.cpp]])")
