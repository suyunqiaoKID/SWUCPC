add_test(NAME judge_build COMMAND swucpc-judge)
set_tests_properties(judge_build PROPERTIES PASS_REGULAR_EXPRESSION "SWUCPC judge ${REVISION}")
