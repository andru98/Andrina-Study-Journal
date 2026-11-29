"""
LeetCode 125. Valid Palindrome (Easy)
https://leetcode.com/problems/valid-palindrome/

A phrase is a palindrome if, after lowercasing everything and removing
non-alphanumeric characters, it reads the same forward and backward.
Given a string `s`, return True if it is a palindrome, False otherwise.

Approaches (n = len(s)):

    1. Clean and reverse        O(n) time   O(n) space   (brute force)
    2. Clean + two pointers     O(n) time   O(n) space
    3. In-place two pointers    O(n) time   O(1) space   <- best answer

Run this file directly to check every approach against a few test cases.
"""


class Solution:

    # ------------------------------------------------------------------
    # Approach 1: Clean and reverse (brute force)
    # Build a cleaned copy (lowercase letters and digits only) and check
    # whether it equals its own reverse. Easy to read, but it builds two
    # extra strings.
    #
    # Time:  O(n). One pass to clean, one to reverse, one to compare.
    # Space: O(n). The cleaned string plus its reversed copy.
    # ------------------------------------------------------------------
    def isPalindromeCleanReverse(self, s: str) -> bool:
        cleaned = ""

        for ch in s:
            if ch.isalnum():
                cleaned += ch.lower()

        return cleaned == cleaned[::-1]

    # ------------------------------------------------------------------
    # Approach 2: Clean + two pointers
    # Still builds the cleaned string, but compares from both ends instead
    # of making a reversed copy, and stops at the first mismatch.
    #
    # Time:  O(n)
    # Space: O(n) for the cleaned string.
    # ------------------------------------------------------------------
    def isPalindromeCleanTwoPointers(self, s: str) -> bool:
        cleaned = [ch.lower() for ch in s if ch.isalnum()]

        left, right = 0, len(cleaned) - 1

        while left < right:
            if cleaned[left] != cleaned[right]:
                return False
            left += 1
            right -= 1

        return True

    # ------------------------------------------------------------------
    # Approach 3: In-place two pointers
    # No cleaned copy at all. One pointer starts at each end and skips
    # over anything that isn't a letter or digit. When both point at real
    # characters, compare them (lowercased) and move inward.
    #
    # Time:  O(n). Each pointer moves across the string at most once.
    # Space: O(1). Just two index variables.
    # ------------------------------------------------------------------
    def isPalindromeInPlace(self, s: str) -> bool:
        left, right = 0, len(s) - 1

        while left < right:
            # skip junk on the left and on the right
            while left < right and not s[left].isalnum():
                left += 1
            while left < right and not s[right].isalnum():
                right -= 1

            if s[left].lower() != s[right].lower():
                return False

            left += 1
            right -= 1

        return True


def run_tests() -> None:
    sol = Solution()
    approaches = [
        ("clean + reverse", sol.isPalindromeCleanReverse),
        ("clean + 2 ptrs", sol.isPalindromeCleanTwoPointers),
        ("in-place 2 ptrs", sol.isPalindromeInPlace),
    ]

    # (s, expected)
    cases = [
        ("A man, a plan, a canal: Panama", True),   # LeetCode example 1
        ("race a car", False),                      # example 2
        (" ", True),                                # example 3, empty after cleaning
        ("", True),                                 # empty string
        ("a", True),                                # single character
        (".,", True),                               # only punctuation
        ("0P", False),                              # digit vs letter, not equal
        ("ab_a", True),                             # underscore is not alphanumeric
        ("Was it a car or a cat I saw?", True),
        ("ab", False),
    ]

    for name, fn in approaches:
        for s, expected in cases:
            result = fn(s)
            assert result == expected, (
                f"{name} failed on s={s!r}: got {result}, expected {expected}"
            )
        print(f"{name:<16} passed {len(cases)} cases")


if __name__ == "__main__":
    run_tests()
