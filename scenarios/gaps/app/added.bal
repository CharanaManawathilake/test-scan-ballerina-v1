import ballerina/scan;

public function fifth() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "New code"}
    int value = checkpanic int:fromString("5");
    return value;
}

public function sixth() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Also new code"}
    int value = checkpanic int:fromString("6");
    return value;
}
// own 2
