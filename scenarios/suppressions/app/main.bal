import ballerina/scan;

public function first() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Changed reason"}
    int value = checkpanic int:fromString("1");
    return value;
}

public function second() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Second reason"}
    int value = checkpanic int:fromString("2");
    return value;
}

public function third() returns int {
    int value = checkpanic int:fromString("3");
    return value;
}

public function fourth() returns int {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Stays suppressed"}
    int value = checkpanic int:fromString("4");
    return value;
}
