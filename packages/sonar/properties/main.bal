public function main() {
    // Issue: ballerina:1, checkpanic instead of check.
    int quantity = checkpanic int:fromString("3");
    _ = quantity;
}
