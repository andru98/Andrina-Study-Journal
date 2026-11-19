"""
LeetCode 1. Two Sum (Easy)
https://leetcode.com/problems/two-sum/

Given an array of integers `nums` and an integer `target`, return the indices
of the two numbers that add up to `target`. Exactly one solution exists and
the same element can't be used twice.

Three approaches, from slowest to fastest:

    1. Brute force     O(n^2) time   O(1) space
    2. Hash map        O(n)   time   O(n) space   <- best answer
    3. Two pointers    O(n log n)    O(n) space   (needs a sorted copy)

Run this file directly to check all three against a few test cases.
"""

from typing import List


class Solution:

    # ------------------------------------------------------------------
    # Approach 1: Brute force
    # Try every pair. Simple and uses no extra memory, but the nested loop
    # gets slow once the array is large.
    # ------------------------------------------------------------------
    def twoSumBruteForce(self, nums: List[int], target: int) -> List[int]:
        n = len(nums)

        for i in range(n):
            # start j at i + 1 so we never reuse the same element
            for j in range(i + 1, n):
                if nums[i] + nums[j] == target:
                    return [i, j]

        return []

    # ------------------------------------------------------------------
    # Approach 2: One pass hash map (complement lookup)
    # For each number, the partner we need is (target - num). Instead of
    # scanning for it, keep a dict of numbers we've already seen and look
    # it up in O(1).
    # ------------------------------------------------------------------
    def twoSumHashMap(self, nums: List[int], target: int) -> List[int]:
        seen = {}  # value -> index

        for i, num in enumerate(nums):
            complement = target - num

            if complement in seen:
                return [seen[complement], i]

            # add AFTER the check, so an element can't pair with itself
            seen[num] = i

        return []

    # ------------------------------------------------------------------
    # Approach 3: Two pointers
    # Two pointers only works on sorted data, but sorting destroys the
    # original indices, which is what the problem asks for. So we sort
    # (value, original_index) pairs and carry the index along.
    #
    # Then: if the sum is too small, move the left pointer up for a bigger
    # number; if too big, move the right pointer down.
    #
    # The sort makes this O(n log n), so it loses to the hash map here.
    # It's a better fit for the "sorted input" variant (Two Sum II) where
    # no sorting is needed and space drops to O(1).
    # ------------------------------------------------------------------
    def twoSumTwoPointers(self, nums: List[int], target: int) -> List[int]:
        pairs = sorted((num, i) for i, num in enumerate(nums))

        left, right = 0, len(pairs) - 1

        while left < right:
            current = pairs[left][0] + pairs[right][0]

            if current == target:
                return [pairs[left][1], pairs[right][1]]
            elif current < target:
                left += 1
            else:
                right -= 1

        return []


def run_tests() -> None:
    sol = Solution()
    approaches = [
        ("brute force", sol.twoSumBruteForce),
        ("hash map", sol.twoSumHashMap),
        ("two pointers", sol.twoSumTwoPointers),
    ]

    # (nums, target, expected indices)
    cases = [
        ([2, 7, 11, 15], 9, [0, 1]),    # LeetCode example 1
        ([3, 2, 4], 6, [1, 2]),         # example 2: 3 + 3 would reuse index 0
        ([3, 3], 6, [0, 1]),            # duplicate values
        ([-1, -2, -3, -4, -5], -8, [2, 4]),  # negatives
        ([0, 4, 3, 0], 0, [0, 3]),      # zeros
    ]

    for name, fn in approaches:
        for nums, target, expected in cases:
            result = fn(nums, target)
            # the problem allows any order, so compare sorted
            assert sorted(result) == expected, (
                f"{name} failed on nums={nums}, target={target}: got {result}"
            )
        print(f"{name:<13} passed {len(cases)} cases")


if __name__ == "__main__":
    run_tests()
