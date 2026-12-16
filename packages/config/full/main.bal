import ballerina/scan;

public function main() {
    @scan:Suppress {rules: ["ballerina:1"], reason: "Literal input that always parses"}
    int suppressed = checkpanic int:fromString("1");
    // Issue: ballerina:1, not suppressed.
    int active = checkpanic int:fromString("2");
    _ = suppressed + active;
}

function selfAssign() {
    int value = 1;
    value = value;
    _ = value;
}
