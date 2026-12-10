#include <iostream>
#include <fstream>
#include <string>
#include <random>
using namespace std;

mt19937 gen(42);

void write_matrix(ofstream& fout, int n, int m, int low, int high) {

	uniform_int_distribution<int> dist(low, high);

	fout << n << " " << m << '\n';

	for (int i = 0; i < n; i++) {
		for (int j = 0; j < m; j++) {
			fout << dist(gen) << " ";
		}
		fout << '\n';
	}
}

void generate_file(int n, int m, string path) {
	ofstream fout(path);
	write_matrix(fout, n, m, 0, 255);
	write_matrix(fout, 3, 3, -5, 5);
	fout.close();
}

int main() {
	string base = "../data/";

	generate_file(10, 10, base + "date_10x10.txt");
	generate_file(1000, 1000, base + "date_1000x1000.txt");
	generate_file(10000, 10000, base + "date_10000x10000.txt");

	cout << "Done\n";
	return 0;
}
