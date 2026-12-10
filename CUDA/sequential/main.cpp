#include <iostream>
#include <fstream>
#include <string>
#include <chrono>
#include <thread>
#include <vector>
#include <barrier>

using namespace std;

int** F;
int C[3][3];
int n, m;

string read_file(string path) {
	ifstream fin(path, ios::binary);
	if (!fin) {
		cout << "Cannot open " << path << endl;
		exit(1);
	}
	fin.seekg(0, ios::end);
	long long size = fin.tellg();
	fin.seekg(0, ios::beg);
	string content(size, ' ');
	fin.read(&content[0], size);
	return content;
}

int read_int(const string& content, long long& pos) {
	while (content[pos] == ' ' || content[pos] == '\n' || content[pos] == '\r') {
		pos++;
	}
	bool negative = false;
	if (content[pos] == '-') {
		negative = true;
		pos++;
	}
	int value = 0;
	while (pos < (long long)content.size() && content[pos] >= '0' && content[pos] <= '9') {
		value = value * 10 + (content[pos] - '0');
		pos++;
	}
	if (negative) {
		return -value;
	}
	return value;
}

void read_input(string path) {
	string content = read_file(path);
	long long pos = 0;
	n = read_int(content, pos);
	m = read_int(content, pos);

	F = new int* [n];
	for (int i = 0; i < n; i++) {
		F[i] = new int[m];
	}

	for (int i = 0; i < n; i++)
		for (int j = 0; j < m; j++)
			F[i][j] = read_int(content, pos);

	read_int(content, pos);
	read_int(content, pos);
	for (int i = 0; i < 3; i++)
		for (int j = 0; j < 3; j++)
			C[i][j] = read_int(content, pos);
}

void write_output(string path) {
	string content = "";
	content.reserve((long long)n * m * 6);
	content += to_string(n) + " " + to_string(m) + "\n";
	for (int i = 0; i < n; i++) {
		for (int j = 0; j < m; j++) {
			content += to_string(F[i][j]);
			content += ' ';
		}
		content += '\n';
	}
	ofstream fout(path, ios::binary);
	fout.write(content.data(), content.size());
	fout.close();
}

bool compare_files(string path1, string path2) {
	string content1 = read_file(path1);
	string content2 = read_file(path2);
	return content1 == content2;
}

void copy_row(int* source, vector<int>& destination) {
	for (int j = 0; j < m; j++) {
		destination[j] = source[j];
	}
}

void compute_row(int* above, int* row, int* below, int* result) {
	for (int j = 0; j < m; j++) {
		int sum = 0;
		for (int dj = -1; dj <= 1; dj++) {
			int col = j + dj;
			if (col < 0) col = 0;
			if (col > m - 1) col = m - 1;

			sum += above[col] * C[0][dj + 1];
			sum += row[col] * C[1][dj + 1];
			sum += below[col] * C[2][dj + 1];
		}
		result[j] = sum;
	}
}

void convolve_rows(int start, int stop, vector<int>& top, vector<int>& bottom) {
	vector<int>& previous = top;
	vector<int> current(m);

	for (int i = start; i < stop; i++) {
		copy_row(F[i], current);

		int* next;
		if (i + 1 < stop) {
			next = F[i + 1];
		}
		else {
			next = bottom.data();
		}

		compute_row(previous.data(), current.data(), next, F[i]);

		swap(previous, current);
	}
}

void sequential() {
	vector<int> top(m);
	vector<int> bottom(m);
	copy_row(F[0], top);
	copy_row(F[n - 1], bottom);

	convolve_rows(0, n, top, bottom);
}

void horizontal_worker(int start, int stop, barrier<>& sync) {
	vector<int> top(m);
	vector<int> bottom(m);

	int above = start - 1;
	if (above < 0) above = 0;
	if (above > n - 1) above = n - 1;

	int below = stop;
	if (below > n - 1) below = n - 1;

	copy_row(F[above], top);
	copy_row(F[below], bottom);

	sync.arrive_and_wait();

	convolve_rows(start, stop, top, bottom);
}

void horizontal(int p) {
	barrier<> sync(p);
	vector<thread> threads;

	int start = 0;
	int base = n / p;
	int rest = n % p;
	for (int t = 0; t < p; t++) {
		int size = base;
		if (t < rest) {
			size++;
		}
		threads.push_back(thread(horizontal_worker, start, start + size, ref(sync)));
		start += size;
	}

	for (auto& th : threads) th.join();
}

int main(int argc, char* argv[]) {

	string cs = argv[1];
	int p = stoi(argv[2]);

	string base = "../data/";
	string seqPath = base + "output_" + cs + ".txt";
	string parPath = base + "output_" + cs + "_par.txt";

	read_input(base + "date_" + cs + ".txt");

	auto start = chrono::high_resolution_clock::now();
	if (p == 0) {
		sequential();
	}
	else {
		horizontal(p);
	}
	auto stop = chrono::high_resolution_clock::now();
	chrono::duration<double, milli> duration = stop - start;

	bool correct = true;
	if (p == 0) {
		write_output(seqPath);
	}
	else {
		write_output(parPath);
		correct = compare_files(seqPath, parPath);
	}

	for (int i = 0; i < n; i++) {
		delete[] F[i];
	}
	delete[] F;

	if (!correct) {
		cout << "WRONG RESULT" << endl;
	}

	cout << duration.count() << endl;
	return 0;
}
