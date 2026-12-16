public isolated function third() returns int {
    int value = checkpanic int:fromString("3");
    return value;
}
