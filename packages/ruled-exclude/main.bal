public function main() {
    // Issue: ballerina:1, checkpanic instead of check.
    int quantity = checkpanic int:fromString("3");
    // Issue: ballerina:10, variable assigned to itself.
    quantity = quantity;
    _ = quantity;
}
