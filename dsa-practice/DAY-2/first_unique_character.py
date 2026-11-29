"""
LeetCode 387. First Unique Character in a String (Easy)
https://leetcode.com/problems/first-unique-character-in-a-string/

Given a string `s`, find the first non-repeating character and return its
index. If there isn't one, return -1. (`s` has lowercase English letters.)

The key idea for every fast approach is two passes:
    pass 1: find out which characters repeat
    pass 2: walk `s` in its ORIGINAL order and return the first one that
            doesn't repeat

Approaches (n = len(s), k = size of the alphabet):

    1. Brute force          O(n^2)   time   O(1) space
    2. Hash map count       O(n)     time   O(k) space   <- best general answer
    3. collections.Counter  O(n)     time   O(k) space   (same idea, built in)
    4. Two sets             O(n)     time   O(k) space   (seen + repeated)
    5. Alphabet find/rfind  O(26n)   time   O(1) space   (lowercase letters only)

Run this file directly to check every approach against a few test cases.
"""

from collections import Counter
from string import ascii_lowercase


class Solution:

    # ------------------------------------------------------------------
    # Approach 1: Brute force
    # For each character, scan the whole string for another copy of it.
    # The first character with no other copy is the answer.
    #
    # Why j starts at 0 and not i + 1: a twin of s[i] can sit BEFORE it
    # too. In "aab", the 'a' at index 1 repeats because of index 0, and a
    # forward-only scan would miss that and wrongly return 1.
    #
    # Why i != j: a character always equals itself, so without this check
    # every character would "match" and the answer would always be -1.
    #
    # Time:  O(n^2). For each of n characters we scan up to n others.
    # Space: O(1). No extra data structures.
    # ------------------------------------------------------------------
    def firstUniqCharBruteForce(self, s: str) -> int:
        n = len(s)

        for i in range(n):
            is_unique = True

            for j in range(n):
                # skip comparing a character with itself
                if i != j and s[i] == s[j]:
                    is_unique = False
                    break

            if is_unique:
                return i

        return -1

    # ------------------------------------------------------------------
    # Approach 2: Hash map count (two passes)
    # Pass 1 counts how many times each character appears.
    # Pass 2 goes through s in order and returns the first index whose
    # character has a count of 1.
    #
    # Time:  O(n), two passes over the string.
    # Space: O(k), one entry per distinct character (at most 26 here).
    # ------------------------------------------------------------------
    def firstUniqCharHashMap(self, s: str) -> int:
        count = {}

        for ch in s:
            count[ch] = count.get(ch, 0) + 1

        for i, ch in enumerate(s):
            if count[ch] == 1:
                return i

        return -1

    # ------------------------------------------------------------------
    # Approach 3: collections.Counter
    # Same two-pass idea. Counter builds the counts for us.
    #
    # Time:  O(n)
    # Space: O(k)
    # ------------------------------------------------------------------
    def firstUniqCharCounter(self, s: str) -> int:
        count = Counter(s)

        for i, ch in enumerate(s):
            if count[ch] == 1:
                return i

        return -1

    # ------------------------------------------------------------------
    # Approach 4: Two sets
    # `seen` holds every character we've met. If we meet one a second
    # time, it goes into `repeated`. Then walk s in order and return the
    # first character that never made it into `repeated`.
    #
    # Time:  O(n)
    # Space: O(k)
    # ------------------------------------------------------------------
    def firstUniqCharTwoSets(self, s: str) -> int:
        seen = set()
        repeated = set()

        for ch in s:
            if ch in seen:
                repeated.add(ch)
            else:
                seen.add(ch)

        for i, ch in enumerate(s):
            if ch not in repeated:
                return i

        return -1

    # ------------------------------------------------------------------
    # Approach 5: Alphabet find / rfind
    # For each letter a-z, find() gives its first index and rfind() its
    # last index. If they're the same index (and it exists), that letter
    # appears exactly once. Keep the smallest such index.
    #
    # Time:  O(26 * n), which is O(n) since 26 is a constant.
    # Space: O(1).
    # Only works for the lowercase-letters constraint.
    # ------------------------------------------------------------------
    def firstUniqCharAlphabet(self, s: str) -> int:
        n = len(s)
        best = n  # n means "nothing found yet"

        for ch in ascii_lowercase:
            first = s.find(ch)

            if first != -1 and first == s.rfind(ch):
                best = min(best, first)

        return best if best != n else -1


def run_tests() -> None:
    sol = Solution()
    approaches = [
        ("brute force", sol.firstUniqCharBruteForce),
        ("hash map", sol.firstUniqCharHashMap),
        ("counter", sol.firstUniqCharCounter),
        ("two sets", sol.firstUniqCharTwoSets),
        ("alphabet", sol.firstUniqCharAlphabet),
    ]

    # (s, expected index)
    cases = [
        ("leetcode", 0),        # LeetCode example 1
        ("loveleetcode", 2),    # example 2
        ("aabb", -1),           # example 3, nothing unique
        ("z", 0),               # single character
        ("abca", 1),            # first char repeats, answer is later
        ("aadadaad", -1),       # repeats spread out
        ("abcabc", -1),         # every letter appears twice
        ("dddccdbba", 8),       # unique one is last
    ]

    for name, fn in approaches:
        for s, expected in cases:
            result = fn(s)
            assert result == expected, (
                f"{name} failed on s={s!r}: got {result}, expected {expected}"
            )
        print(f"{name:<12} passed {len(cases)} cases")


if __name__ == "__main__":
    run_tests()
