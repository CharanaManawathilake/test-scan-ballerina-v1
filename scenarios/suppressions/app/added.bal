import ballerina/scan;

public function fifth() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Better reason"}
    int value = checkpanic int:fromString("5");
    return value;
}

public function sixth() returns int {
    // Not accepted after all.
    int value = checkpanic int:fromString("6");
    return value;
}
