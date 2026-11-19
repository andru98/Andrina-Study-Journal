"""
LeetCode 217. Contains Duplicate (Easy)
https://leetcode.com/problems/contains-duplicate/

Given an integer array `nums`, return True if any value appears at least
twice, and False if every element is distinct.

Approaches:

    1. Brute force       O(n^2) time   O(1) space
    2. Sorting           O(n log n)    O(1) extra space (if sorting in place)
    3. Seen set          O(n) time     O(n) space   <- best answer
    4. Set length        O(n) time     O(n) space   (same idea, one line)

Run this file directly to check all approaches against a few test cases.
"""

from typing import List


class Solution:

    # ------------------------------------------------------------------
    # Approach 1: Brute force
    # Compare every pair. No extra memory, but too slow for big inputs.
    # ------------------------------------------------------------------
    def containsDuplicateBruteForce(self, nums: List[int]) -> bool:
        n = len(nums)

        for i in range(n):
            # j starts at i + 1 so an element is never compared to itself
            for j in range(i + 1, n):
                if nums[i] == nums[j]:
                    return True

        return False

    # ------------------------------------------------------------------
    # Approach 2: Sorting
    # After sorting, equal values sit next to each other, so we only have
    # to compare neighbors. The sort dominates the cost.
    # Note: sorted() makes a copy so the caller's list isn't changed.
    # Using nums.sort() would save memory but mutate the input.
    # ------------------------------------------------------------------
    def containsDuplicateSorting(self, nums: List[int]) -> bool:
        ordered = sorted(nums)

        for i in range(1, len(ordered)):
            if ordered[i] == ordered[i - 1]:
                return True

        return False

    # ------------------------------------------------------------------
    # Approach 3: Seen set
    # Walk through the array once and remember every value we've met.
    # If the current value is already in `seen`, it's a duplicate.
    # Set lookups are O(1) on average, so the whole thing is O(n).
    # We can also stop early at the first duplicate.
    # ------------------------------------------------------------------
    def containsDuplicateSeen(self, nums: List[int]) -> bool:
        seen = set()

        for num in nums:
            if num in seen:
                return True
            seen.add(num)

        return False

    # ------------------------------------------------------------------
    # Approach 4: Set length
    # A set drops duplicates, so if it ends up smaller than the list,
    # something repeated. Short and clean, but it always builds the full
    # set, while the seen approach can exit early.
    # ------------------------------------------------------------------
    def containsDuplicateSetLength(self, nums: List[int]) -> bool:
        return len(set(nums)) < len(nums)


def run_tests() -> None:
    sol = Solution()
    approaches = [
        ("brute force", sol.containsDuplicateBruteForce),
        ("sorting", sol.containsDuplicateSorting),
        ("seen set", sol.containsDuplicateSeen),
        ("set length", sol.containsDuplicateSetLength),
    ]

    # (nums, expected)
    cases = [
        ([1, 2, 3, 1], True),                  # LeetCode example 1
        ([1, 2, 3, 4], False),                 # example 2
        ([1, 1, 1, 3, 3, 4, 3, 2, 4, 2], True),  # example 3
        ([1], False),                          # single element
        ([], False),                           # empty list
        ([-1, -1], True),                      # negatives
        ([0, 4, 5, 0], True),                  # zero repeated
    ]

    for name, fn in approaches:
        for nums, expected in cases:
            result = fn(nums)
            assert result == expected, (
                f"{name} failed on nums={nums}: got {result}, expected {expected}"
            )
        print(f"{name:<12} passed {len(cases)} cases")


if __name__ == "__main__":
    run_tests()
